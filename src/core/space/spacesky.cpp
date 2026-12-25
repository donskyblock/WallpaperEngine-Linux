// SPDX-License-Identifier: GPL-3.0-or-later
#include "spacesky.h"
#include <QDir>
#include <QFile>
#include <QMutex>
#include <QSaveFile>
#include <QStandardPaths>
#include <QQmlEngine>
#include <QQuickImageProvider>
#include <QThread>
#include <QVector4D>
#include <algorithm>

namespace wpe {
namespace {
const char *const kLooks[] = {"Curtains", "Pillars", "Rays"};
const char *const kSettings[] = {"storm", "energy", "twist", "move", "oxygen", "nitrogen", "hydrogen", "helium", "neon", "sodium"};

// "sky/<size>" is the baked sky; "aurora/<look>,<ten settings>" is the colour-by-height table.
class SpaceImages : public QQuickImageProvider {
public:
    SpaceImages() : QQuickImageProvider(Image, ForceAsynchronousImageLoading) {}
    QImage requestImage(const QString &id, QSize *size, const QSize &) override {
        QImage image;
        if (id.startsWith("sky/")) {
            static QMutex mutex;
            static QImage baked; // one size at a time: a 4096 sky is 64 MB
            const int side = std::clamp(id.mid(4).toInt(), 256, 4096);
            QMutexLocker lock(&mutex);
            if (baked.width() != side) {
                // "Premultiplied" stops Qt scaling the colours by alpha, which holds star density.
                QImage next(side, side, QImage::Format_RGBA8888_Premultiplied);
                // Kept on disk: baking the larger sizes takes many core-seconds.
                const auto dir = QStandardPaths::writableLocation(QStandardPaths::GenericCacheLocation) + "/wpe-linux";
                const auto path = QString("%1/sky-v1-%2.rgba").arg(dir).arg(side);
                QFile cached(path);
                const qint64 bytes = next.sizeInBytes();
                if (!(cached.size() == bytes && cached.open(QIODevice::ReadOnly) && cached.read(reinterpret_cast<char *>(next.bits()), bytes) == bytes)) {
                    space::bakeSky(side, next.bits(), std::max(1, QThread::idealThreadCount() / 2));
                    QDir().mkpath(dir);
                    QSaveFile out(path);
                    if (out.open(QIODevice::WriteOnly)) { out.write(reinterpret_cast<const char *>(next.constBits()), bytes); out.commit(); }
                }
                baked = next;
            }
            image = baked;
        } else {
            const auto parts = id.mid(7).split(',');
            space::AuroraSettings set{};
            for (int i = 0; i < space::SettingCount; ++i) set[i] = parts.value(i + 1).toInt();
            const auto data = space::makeAurora(space::Look(std::clamp(parts.value(0).toInt(), 0, 2)), set, 6);
            float peak = 1e-6f;
            for (const auto &c : data.colour) for (float v : c) peak = std::max(peak, v);
            image = QImage(space::AuroraLevels, 1, QImage::Format_RGBA8888_Premultiplied);
            for (int i = 0; i < space::AuroraLevels; ++i) {
                uchar *p = image.scanLine(0) + 4 * i;
                for (int k = 0; k < 3; ++k) p[k] = uchar(std::sqrt(data.colour[i][k] / peak) * 255 + 0.5f);
                p[3] = 255;
            }
        }
        if (size) *size = image.size();
        return image;
    }
};
}

SpaceSky::SpaceSky(QObject *parent) : QObject(parent) {
    connect(this, &SpaceSky::configChanged, this, [this] { if (m_complete) write(); });
}
void SpaceSky::componentComplete() {
    if (auto *engine = qmlEngine(this); engine && !engine->imageProvider("wpespace")) engine->addImageProvider("wpespace", new SpaceImages);
    m_complete = true;
    m_clock.start();
    write();
    emit configChanged();
}
double SpaceSky::number(const char *key, double fallback, double low, double high) const {
    bool ok = false;
    const double v = m_config.value(key).toDouble(&ok);
    return std::clamp(ok && std::isfinite(v) ? v : fallback, low, high);
}
space::Look SpaceSky::look() const {
    const auto name = m_config.value("auroraLook").toString();
    for (int i = 0; i < 3; ++i) if (name == kLooks[i]) return space::Look(i);
    return space::Curtains;
}
space::AuroraSettings SpaceSky::settings() const {
    const auto l = look();
    auto set = space::usualAurora(l);
    for (int i = 0; i < space::SettingCount; ++i) {
        const auto key = QString("%1_%2").arg(QString(kLooks[l]).toLower(), kSettings[i]).toUtf8();
        const double high = i == space::Move ? 1000 : i >= space::Oxygen ? 300 : 100;
        set[i] = int(number(key.constData(), set[i], 0, high));
    }
    return set;
}
void SpaceSky::advance() {
    if (!m_complete) return;
    const double dt = std::min(0.25, m_clock.restart() / 1000.0);
    m_sim.advance(dt * number("speed", 100, 0, 1000) / 100);
    m_auroraSeconds += dt * settings()[space::Move] / 100.0;
    write();
}
void SpaceSky::write() {
    m_sim.setStarFromTop(number("sun", 20, 0, 60));
    m_sim.write(m_frame, {}, {}, 1, {number("detail", 6, 1, 10), number("stars", 100, 0, 300) / 100,
                                     number("nebulas", 100, 0, 300) / 100, number("brightness", 100, 10, 300) / 100, 0, 1});
    emit frameChanged();
}
QVariantList SpaceSky::frame() const {
    QVariantList out;
    out.reserve(space::SimFloats / 4);
    for (int i = 0; i < space::SimFloats; i += 4) out << QVector4D(m_frame[i], m_frame[i + 1], m_frame[i + 2], m_frame[i + 3]);
    return out;
}
QVariantMap SpaceSky::aurora() const {
    const auto set = settings();
    const auto data = space::makeAurora(look(), set, int(number("detail", 6, 1, 10)));
    float peak = 1e-6f;
    for (const auto &c : data.colour) for (float v : c) peak = std::max(peak, v);
    QStringList id{QString::number(int(look()))};
    for (int v : set) id << QString::number(v);
    return {{"look", int(look())}, {"shape", QVector4D(data.strength, data.twist, data.distance, data.steps)},
            {"from", data.from}, {"span", data.span}, {"peak", peak}, {"url", "image://wpespace/aurora/" + id.join(',')}};
}
QString SpaceSky::skyUrl() const {
    return m_complete ? QString("image://wpespace/sky/%1").arg(space::skySizeFor(int(number("detail", 6, 1, 10)))) : QString();
}
}
