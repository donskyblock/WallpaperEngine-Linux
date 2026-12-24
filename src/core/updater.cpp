// SPDX-License-Identifier: GPL-3.0-or-later
#include "updater.h"
#include <QCoreApplication>
#include <QCryptographicHash>
#include <QFile>
#include <QFileInfo>
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>
#include <QNetworkReply>
#include <QProcess>
#include <QRegularExpression>
#include <QSettings>
#include <QStandardPaths>
#include <QSysInfo>
#include <QVersionNumber>

namespace wpe {
namespace {
constexpr auto kLatest = "https://api.github.com/repos/donskyblock/WallpaperEngine-Linux/releases/latest";
QString preferences() { return QStandardPaths::writableLocation(QStandardPaths::GenericConfigLocation) + "/wpe-linux/updater.ini"; }
bool packageOwned(const QString &file) {
    const QList<QPair<QString, QStringList>> queries{{"pacman", {"-Qo"}}, {"dpkg", {"-S"}}, {"rpm", {"-qf"}}};
    for (const auto &q : queries) {
        const auto tool = QStandardPaths::findExecutable(q.first);
        if (!tool.isEmpty() && QProcess::execute(tool, q.second + QStringList{file}) == 0) return true;
    }
    return false;
}
}
Updater::Release Updater::parseRelease(const QByteArray &json, const QString &arch) {
    const auto o = QJsonDocument::fromJson(json).object();
    if (o.value("draft").toBool() || o.value("prerelease").toBool()) return {};
    // The version comes from the archive name: release tags are free-form ("V1").
    const QRegularExpression pattern("^wpe-linux-(\\d+(?:\\.\\d+)+)-linux-" + QRegularExpression::escape(arch) + "\\.tar\\.gz$");
    Release r;
    QHash<QString, QUrl> assets;
    for (const auto &v : o.value("assets").toArray()) {
        const auto a = v.toObject();
        const auto name = a.value("name").toString();
        const QUrl url(a.value("browser_download_url").toString());
        if (url.scheme() != "https" || url.host() != "github.com") continue;
        assets[name] = url;
        if (const auto m = pattern.match(name); m.hasMatch()) { r.version = m.captured(1); r.archiveName = name; r.archive = url; }
    }
    r.sums = assets.value("wpe-linux-" + r.version + "-SHA256SUMS");
    if (r.sums.isEmpty()) return {};
    r.notes = o.value("body").toString().left(8000);
    r.page = o.value("html_url").toString();
    return r;
}
bool Updater::newer(const QString &candidate, const QString &current) {
    return QVersionNumber::compare(QVersionNumber::fromString(candidate), QVersionNumber::fromString(current)) > 0;
}
QString Updater::checksumFor(const QByteArray &sums, const QString &name) {
    for (const auto &line : sums.split('\n')) {
        const auto parts = line.simplified().split(' ');
        if (parts.size() == 2 && QString::fromUtf8(parts[1]) == name && parts[0].size() == 64) return QString::fromLatin1(parts[0]).toLower();
    }
    return {};
}
Updater::Updater(QObject *parent) : QObject(parent) {
    m_daily.setInterval(24 * 60 * 60 * 1000);
    connect(&m_daily, &QTimer::timeout, this, &Updater::check);
    if (automatic()) { m_daily.start(); QTimer::singleShot(8000, this, &Updater::check); }
}
bool Updater::automatic() const { return QSettings(preferences(), QSettings::IniFormat).value("automatic", true).toBool(); }
void Updater::setAutomatic(bool on) {
    QSettings(preferences(), QSettings::IniFormat).setValue("automatic", on);
    if (on) m_daily.start(); else m_daily.stop();
    emit changed();
}
void Updater::set(const QString &state, const QString &message) { m_state = state; m_message = message; emit changed(); }
QString Updater::prefix() { return QFileInfo(QCoreApplication::applicationDirPath()).path(); }
bool Updater::canInstall() const {
    // Only a normal install.sh / release layout is replaced. Build trees and distro packages are not.
    const auto app = QCoreApplication::applicationFilePath();
    return QFileInfo(QCoreApplication::applicationDirPath()).fileName() == "bin"
        && QFileInfo::exists(prefix() + "/libexec/wpe-wallpaper-host") && !packageOwned(app);
}
void Updater::get(const QUrl &url, qint64 limit, std::function<void(QByteArray, QString)> done) {
    QNetworkRequest request(url);
    request.setRawHeader("User-Agent", "wpe-linux-updater");
    request.setTransferTimeout(30000);
    request.setAttribute(QNetworkRequest::RedirectPolicyAttribute, QNetworkRequest::NoLessSafeRedirectPolicy);
    auto *reply = m_network.get(request);
    connect(reply, &QNetworkReply::downloadProgress, this, [this, reply, limit](qint64 got, qint64 total) {
        if (got > limit) reply->abort();
        if (m_state == "downloading" && total > 0) { m_progress = double(got) / total; emit changed(); }
    });
    connect(reply, &QNetworkReply::finished, this, [reply, done, limit] {
        reply->deleteLater();
        const int status = reply->attribute(QNetworkRequest::HttpStatusCodeAttribute).toInt();
        const auto data = reply->readAll();
        if (reply->error() != QNetworkReply::NoError || status != 200 || data.size() > limit)
            done({}, status == 403 ? "GitHub rate limit reached. Try again later." : reply->errorString());
        else done(data, {});
    });
}
void Updater::check() {
    if (m_state == "checking" || m_state == "downloading" || m_state == "installing" || m_state == "installed") return;
    set("checking");
    get(QUrl(kLatest), 2 * 1024 * 1024, [this](QByteArray data, QString error) {
        if (!error.isEmpty()) { set("error", error); return; }
        m_release = parseRelease(data, QSysInfo::currentCpuArchitecture());
        if (!m_release.valid()) set("error", "The latest release has no build for this computer.");
        else if (!newer(m_release.version, QCoreApplication::applicationVersion())) set("current");
        else set("available");
    });
}
void Updater::download() {
    if (m_state != "available" || !canInstall()) return;
    m_progress = 0;
    set("downloading");
    get(m_release.sums, 65536, [this](QByteArray sums, QString error) {
        m_hash = checksumFor(sums, m_release.archiveName);
        if (!error.isEmpty() || m_hash.isEmpty()) { set("error", error.isEmpty() ? "Release checksum is missing." : error); return; }
        get(m_release.archive, 512LL * 1024 * 1024, [this](QByteArray data, QString failure) {
            if (!failure.isEmpty()) { set("error", failure); return; }
            if (QString::fromLatin1(QCryptographicHash::hash(data, QCryptographicHash::Sha256).toHex()) != m_hash) { set("error", "Checksum mismatch. Nothing was installed."); return; }
            m_dir = std::make_unique<QTemporaryDir>();
            m_file = m_dir->filePath(m_release.archiveName);
            QFile out(m_file);
            if (!out.open(QIODevice::WriteOnly) || out.write(data) != data.size()) { set("error", "Cannot save the download."); return; }
            set("ready");
        });
    });
}
void Updater::install() {
    if (m_state != "ready" || !canInstall()) return;
    set("installing");
    const QString target = prefix();
    // The root shell verifies its own private copy, so the file cannot be swapped after checking.
    // Service files in the archive point at /usr, so other prefixes keep their existing ones.
    const QString script = QStringLiteral(
        "set -eu; d=$(mktemp -d); trap 'rm -rf \"$d\"' EXIT; cp -- \"$1\" \"$d/a.tar.gz\"; "
        "echo \"$2  $d/a.tar.gz\" | sha256sum -c --status; "
        // A build made for another distro must not replace a working one.
        "mkdir \"$d/x\"; tar -xzf \"$d/a.tar.gz\" -C \"$d/x\" usr; "
        "for b in \"$d/x/usr/bin/wpe-linux\" \"$d/x/usr/libexec/wpe-wallpaper-host\"; do "
        "test -x \"$b\" || exit 3; if ldd \"$b\" 2>&1 | grep -q 'not found'; then exit 3; fi; done; "
        "if [ \"$3\" = /usr ]; then tar -xzf \"$d/a.tar.gz\" -C /usr --strip-components=1 --no-same-owner usr; "
        "else tar -xzf \"$d/a.tar.gz\" -C \"$3\" --strip-components=1 --no-same-owner --exclude='usr/lib/systemd' --exclude='usr/share/dbus-1' usr; fi");
    QStringList args{"-c", script, "sh", m_file, m_hash, target};
    QString program = "sh";
    if (!QFileInfo(target + "/bin").isWritable()) {
        program = QStandardPaths::findExecutable("pkexec");
        if (program.isEmpty()) { set("error", "pkexec is needed to install into " + target + "."); return; }
        args.prepend("/bin/sh");
    }
    auto *process = new QProcess(this);
    connect(process, &QProcess::errorOccurred, this, [this, process](QProcess::ProcessError e) {
        if (e == QProcess::FailedToStart) { set("error", "Could not start the installer."); process->deleteLater(); }
    });
    connect(process, &QProcess::finished, this, [this, process](int code) {
        process->deleteLater();
        if (code == 0) set("installed", "Restart to finish updating.");
        else if (code == 3) set("error", "This release was built for different system libraries. Nothing was changed.");
        else set("error", "Installation was cancelled or failed.");
    });
    process->start(program, args);
}
}
