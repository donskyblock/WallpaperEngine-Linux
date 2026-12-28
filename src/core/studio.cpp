// SPDX-License-Identifier: GPL-3.0-or-later
#include "studio.h"
#include "library.h"
#include "nativeproject.h"
#include "providers.h"
#include "stage.h"
#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QJsonArray>
#include <QUrl>
#include <QTemporaryDir>
namespace wpe {
namespace {
QString localPath(const QString &s) { QUrl u(s); return u.isLocalFile() ? u.toLocalFile() : s; }
}
Studio::Studio(Settings *settings, QObject *parent) : QObject(parent), m_settings(settings) {}
QString Studio::root() const { return QDir(m_settings->data().downloadDir).filePath("local"); }
void Studio::fail(const QString &error) { m_error = error; emit changed(); }
QString Studio::readScript(const QString &url) const {
    QFile f(localPath(url));
    return f.open(QIODevice::ReadOnly) && f.size() <= 262144 ? QString::fromUtf8(f.readAll()) : QString();
}
bool Studio::scriptAllowed(const QString &url) const {
    QFile f(localPath(url));
    return f.open(QIODevice::ReadOnly) && trust::isTrusted(trust::hashOf(f.read(262144)));
}
bool Studio::allowScript(const QString &url, const QString &reviewedCode) {
    QFile f(localPath(url));
    if (!f.open(QIODevice::ReadOnly)) return false;
    const auto code = f.read(262144);
    if (QString::fromUtf8(code) != reviewedCode) return false; // changed since it was shown
    return trust::allow(trust::hashOf(code));
}
QString Studio::importMedia(const QString &url) {
    const auto path = localPath(url);
    const auto c = classify(path);
    if (c.kind != Kind::Image && c.kind != Kind::Video) { fail("Choose an image or video file."); return {}; }
    QDir().mkpath(root()); QTemporaryDir dir(root() + "/.import-XXXXXX");
    const auto name = QFileInfo(path).fileName();
    if (!dir.isValid() || !QFile::copy(path, dir.filePath(name)) || !stage::writeJson(dir.filePath("project.json"), {{"title", QFileInfo(path).completeBaseName()}, {"type", kindName(c.kind)}, {"file", name}})) { fail("Cannot import media."); return {}; }
    const auto dest = stage::publish(dir, root());
    if (dest.isEmpty()) { fail("Cannot finish import."); return {}; }
    m_error.clear(); emit changed(); emit installed(dest); return dest;
}
QVariantMap Studio::loadProject(const QString &url) {
    QString path = localPath(url);
    if (QFileInfo(path).isDir()) path = QDir(path).filePath("wallpaper.json");
    QString error;
    auto p = readNativeProject(path, &error);
    if (p.isEmpty()) { fail(error); return {}; }
    auto layers = p.value("layers").toArray();
    for (int i = 0; i < layers.size(); ++i) {
        auto l = layers[i].toObject();
        for (const auto &key : {"source", "fontFile"})
            if (!l.value(key).toString().isEmpty()) l[key] = QUrl::fromLocalFile(QFileInfo(path).dir().filePath(l.value(key).toString())).toString();
        layers[i] = l;
    }
    p["layers"] = layers;
    return p.toVariantMap();
}
QString Studio::saveProject(const QVariantMap &project) {
    auto p = QJsonObject::fromVariantMap(project);
    QDir().mkpath(root()); QTemporaryDir dir(root() + "/.create-XXXXXX");
    if (!dir.isValid()) { fail("Cannot create project directory."); return {}; }
    auto layers = p.value("layers").toArray();
    for (int i = 0; i < layers.size(); ++i) {
        auto l = layers[i].toObject();
        const auto type = l.value("type").toString();
        if (type == "image" || type == "video") {
            const auto c = classify(localPath(l.value("source").toString()));
            if ((type == "image" && c.kind != Kind::Image) || (type == "video" && c.kind != Kind::Video)) { fail("Layer asset type does not match file."); return {}; }
        }
        for (const auto &key : {"source", "fontFile"}) {
            const auto source = localPath(l.value(key).toString());
            if (source.isEmpty()) continue;
            const auto name = QString("%1-%2.%3").arg(QString(key) == "source" ? "asset" : "font").arg(i).arg(QFileInfo(source).suffix().toLower());
            if (!QFile::copy(source, dir.filePath(name))) { fail("Cannot copy layer asset."); return {}; }
            l[key] = name;
        }
        layers[i] = l;
    }
    // Write the oldest format version that can express the document.
    int version = p.contains("capabilities") || p.contains("dbusSources") || p.value("version").toInt() >= 2 ? 2 : 1;
    const auto caps = p.value("capabilities").toArray();
    if (caps.contains("audio") || caps.contains("system")) version = 3;
    static const QStringList basic{"image", "video", "text", "clock", "widget"};
    for (const auto &v : std::as_const(layers)) {
        const auto layer = v.toObject();
        if (layer.contains("script") || layer.value("type") == "widget") version = std::max(version, 2);
        if (!basic.contains(layer.value("type").toString())) version = 3;
    }
    p["format"] = "wpe-native"; p["version"] = version; p["layers"] = layers;
    QString error;
    if (!validateNativeProject(p, dir.path(), &error)) { fail(error); return {}; }
    if (!stage::writeJson(dir.filePath("wallpaper.json"), p)) { fail("Cannot save wallpaper document."); return {}; }
    const auto dest = stage::publish(dir, root());
    if (dest.isEmpty()) { fail("Cannot finish project."); return {}; }
    m_error.clear(); emit changed(); emit installed(dest); return dest;
}
}
