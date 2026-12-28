// SPDX-License-Identifier: GPL-3.0-or-later
#include "catalog.h"
#include "library.h"
#include "nativeproject.h"
#include "stage.h"
#include <QCryptographicHash>
#include <QFileInfo>
#include <QJsonArray>
#include <QRegularExpression>
#include <QSet>
#include <QStandardPaths>
#include <QTimer>
namespace wpe {
namespace {
constexpr qint64 kMaxFile = 256LL * 1024 * 1024, kMaxProject = 1024LL * 1024 * 1024, kMaxPreview = 2 * 1024 * 1024;

bool httpsUrl(const QUrl &url) { return url.scheme() == "https" && !url.host().isEmpty() && url.userInfo().isEmpty(); }
bool isHash(const QString &s) { static const QRegularExpression re("^[a-fA-F0-9]{64}$"); return re.match(s).hasMatch(); }
bool matches(const QByteArray &data, const QJsonObject &file)
{
    return data.size() == qint64(file.value("bytes").toDouble())
        && QString::fromLatin1(QCryptographicHash::hash(data, QCryptographicHash::Sha256).toHex()) == file.value("sha256").toString().toLower();
}
bool validFile(const QJsonObject &file, qint64 limit)
{
    const double size = file.value("bytes").toDouble(-1);
    return httpsUrl(QUrl(file.value("url").toString())) && isHash(file.value("sha256").toString()) && size >= 1 && size <= limit && size == qint64(size);
}
bool validEntry(const QJsonObject &e, qint64 *total)
{
    const auto kind = e.value("type").toString();
    const auto files = e.value("files").toArray();
    if (e.value("id").toString().isEmpty() || e.value("title").toString().isEmpty() || (kind != "native" && kind != "image" && kind != "video")
        || files.isEmpty() || files.size() > 128) return false;
    QSet<QString> paths;
    *total = 0;
    for (const auto &v : files) {
        const auto file = v.toObject();
        const auto path = file.value("path").toString();
        if (!safeAssetPath(path) || paths.contains(path) || path == Catalog::kSourceFile || !validFile(file, kMaxFile)) return false;
        paths.insert(path);
        *total += qint64(file.value("bytes").toDouble());
    }
    if (*total > kMaxProject) return false;
    if (kind == "native") return paths.contains("wallpaper.json");
    return paths.contains(e.value("entry").toString()) && !paths.contains("wallpaper.json") && !paths.contains("project.json");
}
QString cacheFile() { return QStandardPaths::writableLocation(QStandardPaths::GenericCacheLocation) + "/wpe-linux/catalog.json"; }
}

QVariantList Catalog::parse(const QByteArray &json, bool custom, QString *error)
{
    const auto o = QJsonDocument::fromJson(json).object();
    const auto all = o.value("wallpapers").toArray();
    if (o.value("version").toInt() != 1 || !o.value("wallpapers").isArray() || all.size() > 2000) { *error = tr("This is not a catalogue this version can read."); return {}; }
    const QString thumbs = o.value("thumbs").toString();
    QSet<QString> ids;
    QVariantList out;
    for (const auto &v : all) {
        auto e = v.toObject();
        const auto id = e.value("id").toString();
        qint64 total = 0;
        if (ids.contains(id) || !validEntry(e, &total)) continue;
        ids.insert(id);
        // Only the project's own catalogue may call a wallpaper official.
        const QString origin = custom ? "custom" : e.value("source").toString() == "official" ? "official" : "community";
        const auto preview = e.value("preview").toObject();
        const QString direct = validFile(preview, kMaxPreview) ? preview.value("url").toString() : QString();
        e["origin"] = origin;
        e["key"] = custom ? "custom:" + id : id;
        e["previewUrl"] = !direct.isEmpty() && httpsUrl(QUrl(thumbs)) ? thumbs + QString::fromUtf8(QUrl::toPercentEncoding(id)) : direct;
        e["totalBytes"] = double(total);
        out << e.toVariantMap();
    }
    if (out.isEmpty() && !all.isEmpty()) *error = tr("Nothing in this catalogue is valid.");
    return out;
}

Catalog::Catalog(Settings *settings, QObject *parent, QNetworkAccessManager *network)
    : QObject(parent), m_settings(settings), m_network(network ? network : &m_ownedNetwork) {}

QNetworkReply *Catalog::fetch(const QUrl &url, qint64 limit, Done done)
{
    if (!httpsUrl(url)) { done({}, tr("Downloads need an HTTPS address without a username or password.")); return nullptr; }
    QNetworkRequest req(url);
    req.setTransferTimeout(30000);
    req.setAttribute(QNetworkRequest::RedirectPolicyAttribute, QNetworkRequest::NoLessSafeRedirectPolicy);
    auto *reply = m_network->get(req);
    auto data = std::make_shared<QByteArray>();
    auto oversized = std::make_shared<bool>(false);
    connect(reply, &QNetworkReply::readyRead, this, [this, reply, data, oversized, limit] {
        if (reply->bytesAvailable() > limit - data->size()) { *oversized = true; reply->abort(); return; }
        data->append(reply->readAll());
        if (m_job && reply == m_reply && m_job->total > 0) { m_progress = qMin(1.0, double(m_job->done + data->size()) / m_job->total); emit progressChanged(); }
    });
    auto *deadline = new QTimer(reply);
    deadline->setSingleShot(true);
    connect(deadline, &QTimer::timeout, reply, &QNetworkReply::abort);
    deadline->start(15 * 60 * 1000);
    connect(reply, &QNetworkReply::finished, this, [reply, data, oversized, limit, done] {
        if (reply->isOpen()) data->append(reply->readAll());
        QString error;
        if (*oversized || data->size() > limit) error = tr("The download is larger than it should be.");
        else if (reply->error() != QNetworkReply::NoError) error = reply->errorString();
        else if (reply->attribute(QNetworkRequest::HttpStatusCodeAttribute).toInt() != 200) error = tr("The server did not send the file.");
        reply->deleteLater();
        done(error.isEmpty() ? *data : QByteArray(), error);
    });
    return reply;
}

// ---- browsing --------------------------------------------------------------------------
void Catalog::finishLoading()
{
    --m_loading;
    emit changed();
    if (m_loading == 0) emit loaded();
}

void Catalog::refresh()
{
    if (busy()) return;
    m_loading = 1;
    m_error.clear();
    if (!extraUrl().isEmpty()) loadExtra(extraUrl(), false);
    fetch(QUrl(kUrl), 4 * 1024 * 1024, [this](QByteArray bytes, QString error) {
        QVariantList entries;
        if (error.isEmpty()) entries = parse(bytes, false, &error);
        if (error.isEmpty()) {
            m_main = entries;
            QDir().mkpath(QFileInfo(cacheFile()).absolutePath());
            QSaveFile cache(cacheFile());
            if (cache.open(QIODevice::WriteOnly) && cache.write(bytes) == bytes.size()) cache.commit();
        } else {
            m_error = error;
            QFile cache(cacheFile());
            QString ignored;
            if (m_main.isEmpty() && cache.open(QIODevice::ReadOnly)) m_main = parse(cache.read(4 * 1024 * 1024), false, &ignored);
        }
        finishLoading();
    });
    emit changed();
}

void Catalog::loadExtra(const QString &url, bool remember)
{
    ++m_loading;
    m_extraError.clear();
    fetch(QUrl(url), 4 * 1024 * 1024, [this, url, remember](QByteArray bytes, QString error) {
        QVariantList entries;
        if (error.isEmpty()) entries = parse(bytes, true, &error);
        if (error.isEmpty()) {
            m_extra = entries;
            if (remember) { auto s = m_settings->data(); s.catalogUrl = url; m_settings->set(s); }
        } else m_extraError = error;
        finishLoading();
    });
}

void Catalog::addExtra(const QString &url)
{
    if (busy() || url.trimmed().isEmpty()) return;
    loadExtra(url.trimmed(), true);
    emit changed();
}

void Catalog::removeExtra()
{
    auto s = m_settings->data();
    s.catalogUrl.clear();
    m_settings->set(s);
    m_extra.clear();
    m_extraError.clear();
    emit changed();
}

QVariantMap Catalog::find(const QString &key) const
{
    for (const auto &e : entries())
        if (e.toMap().value("key").toString() == key) return e.toMap();
    return {};
}

// ---- installing ------------------------------------------------------------------------
void Catalog::failInstall(const QString &error)
{
    const QString key = m_installing;
    m_job.reset(); // removes the partial download
    m_installing.clear();
    m_progress = 0;
    emit progressChanged();
    emit installFailed(key, error);
}

void Catalog::cancelInstall() { if (m_reply) m_reply->abort(); }

void Catalog::install(const QString &key)
{
    if (m_job) { emit installFailed(key, tr("Another wallpaper is still downloading.")); return; }
    const auto entry = QJsonObject::fromVariantMap(find(key));
    if (entry.isEmpty()) { emit installFailed(key, tr("There is no wallpaper called \"%1\" in the catalogue.").arg(key)); return; }
    auto job = std::make_unique<Job>();
    job->entry = entry;
    job->key = key;
    job->root = QDir(m_settings->data().downloadDir).filePath("local");
    job->total = qint64(entry.value("totalBytes").toDouble());
    QDir().mkpath(job->root);
    job->dir = std::make_unique<QTemporaryDir>(job->root + "/.install-XXXXXX");
    m_installing = key;
    if (!job->dir->isValid()) { failInstall(tr("Cannot write to the library folder.")); return; }
    m_job = std::move(job);
    m_progress = 0;
    emit progressChanged();
    next(0);
}

// One file at a time, so at most one is held in memory. Nothing is unpacked or run.
void Catalog::next(int i)
{
    const auto files = m_job->entry.value("files").toArray();
    if (i == files.size()) { finishInstall(); return; }
    const auto file = files[i].toObject();
    m_reply = fetch(QUrl(file.value("url").toString()), qint64(file.value("bytes").toDouble()), [this, file, i](QByteArray data, QString error) {
        if (!m_job) return;
        if (!error.isEmpty()) { failInstall(error); return; }
        if (!matches(data, file)) { failInstall(tr("The file on the creator's site has changed since it was checked (SHA-256 mismatch). Nothing was added.")); return; }
        const auto path = m_job->dir->filePath(file.value("path").toString());
        QDir().mkpath(QFileInfo(path).absolutePath());
        QSaveFile out(path);
        if (!out.open(QIODevice::WriteOnly) || out.write(data) != data.size() || !out.commit()) { failInstall(tr("Cannot save the download.")); return; }
        m_job->done += data.size();
        next(i + 1);
    });
}

void Catalog::finishInstall()
{
    const auto &entry = m_job->entry;
    auto &dir = *m_job->dir;
    const auto kind = entry.value("type").toString();
    QString error;
    if (kind == "native") {
        if (readNativeProject(dir.filePath("wallpaper.json"), &error).isEmpty()) { failInstall(error); return; }
    } else {
        if (kindName(classify(dir.filePath(entry.value("entry").toString())).kind) != kind) { failInstall(tr("The file is not the type of wallpaper it says it is.")); return; }
        if (!stage::writeJson(dir.filePath("project.json"), {{"title", entry.value("title")}, {"type", kind}, {"file", entry.value("entry")}})) { failInstall(tr("Cannot save the download.")); return; }
    }
    auto publish = [this] {
        const auto &e = m_job->entry;
        stage::writeJson(m_job->dir->filePath(kSourceFile), {{"key", m_job->key}, {"title", e.value("title")}, {"author", e.value("author")},
                                                            {"license", e.value("license")}, {"homepage", e.value("homepage")}});
        const auto dest = stage::publish(*m_job->dir, m_job->root);
        if (dest.isEmpty()) { failInstall(tr("Cannot write to the library folder.")); return; }
        const QString key = m_job->key;
        m_job.reset();
        m_installing.clear();
        m_progress = 0;
        emit progressChanged();
        emit installed(dest, key);
    };
    // A thumbnail is nice to have: without one the library draws its own.
    const auto preview = entry.value("preview").toObject();
    const auto suffix = QFileInfo(QUrl(preview.value("url").toString()).path()).suffix().toLower();
    if (kind == "image" || !QStringList{"jpg", "jpeg", "png", "webp"}.contains(suffix) || !validFile(preview, kMaxPreview)) { publish(); return; }
    m_reply = fetch(QUrl(preview.value("url").toString()), kMaxPreview, [this, preview, suffix, publish](QByteArray data, QString failure) {
        if (!m_job) return;
        if (failure.isEmpty() && matches(data, preview)) {
            QFile out(m_job->dir->filePath(".wpe-preview." + suffix));
            if (out.open(QIODevice::WriteOnly)) out.write(data);
        }
        publish();
    });
}
}
