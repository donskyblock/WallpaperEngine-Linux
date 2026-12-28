// SPDX-License-Identifier: GPL-3.0-or-later
#include "nativeproject.h"
#include "catalog.h"
#include "changelog.h"
#include "studio.h"
#include "library.h"
#include <QtTest>
#include <QJsonArray>
#include <QJsonDocument>
#include <QNetworkReply>
#include <QTimer>
#include <QCryptographicHash>
#include <cstring>
using namespace wpe;
class MemoryReply : public QNetworkReply {
    QByteArray m_data;
    qint64 m_offset = 0;
public:
    MemoryReply(const QNetworkRequest &req, QByteArray data, QObject *parent) : QNetworkReply(parent), m_data(data) {
        setRequest(req); setUrl(req.url()); setAttribute(QNetworkRequest::HttpStatusCodeAttribute, 200);
        open(QIODevice::ReadOnly | QIODevice::Unbuffered);
        QTimer::singleShot(0, this, [this] { emit readyRead(); setFinished(true); emit finished(); });
    }
    void abort() override { setError(OperationCanceledError, "aborted"); }
    qint64 bytesAvailable() const override { return m_data.size() - m_offset + QNetworkReply::bytesAvailable(); }
protected:
    qint64 readData(char *data, qint64 max) override {
        const auto n = qMin(max, m_data.size() - m_offset);
        if (n <= 0) return -1;
        std::memcpy(data, m_data.constData() + m_offset, n); m_offset += n; return n;
    }
};
class MemoryNetwork : public QNetworkAccessManager {
public:
    QHash<QString, QByteArray> responses;
protected:
    QNetworkReply *createRequest(Operation, const QNetworkRequest &req, QIODevice *) override {
        return new MemoryReply(req, responses.value(req.url().path()), this);
    }
};
class TestNative : public QObject {
    Q_OBJECT
    QTemporaryDir config;
    static void put(const QString &path, const QByteArray &data) {
        QFile f(path); QVERIFY(f.open(QIODevice::WriteOnly)); QCOMPARE(f.write(data), data.size());
    }
    static QJsonObject document() {
        return {{"format", "wpe-native"}, {"version", 1}, {"title", "Clock"}, {"background", "#102030"},
                {"layers", QJsonArray{QJsonObject{{"type", "clock"}, {"text", "hh:mm"}, {"x", 0.2}, {"height", 0.3}}}}};
    }
private slots:
    void initTestCase() { qputenv("XDG_CONFIG_HOME", config.path().toUtf8()); }
    void validatesDataOnlyFormat() {
        auto p = document(); QString error; QTemporaryDir d;
        QVERIFY(validateNativeProject(p, d.path(), &error));
        p["version"] = 4; QVERIFY(!validateNativeProject(p, d.path(), &error));
        p = document(); p["layers"] = QJsonArray{QJsonObject{{"type", "qml"}}};
        QVERIFY(!validateNativeProject(p, d.path(), &error));
        p["layers"] = QJsonArray{QJsonObject{{"type", "text"}, {"opacity", 2}}};
        QVERIFY(!validateNativeProject(p, d.path(), &error));
    }
    void rejectsTraversalMissingAssetsAndSymlinks() {
        QTemporaryDir d, outside; QString error;
        put(outside.filePath("secret.png"), "image");
        QVERIFY(QFile::link(outside.path(), d.filePath("linked")));
        for (const auto &path : {QString("../secret.png"), QString("/tmp/a.png"), QString("https://host/a.png"), QString("linked/secret.png"), QString("missing.png")}) {
            auto p = document(); p["layers"] = QJsonArray{QJsonObject{{"type", "image"}, {"source", path}}};
            QVERIFY2(!validateNativeProject(p, d.path(), &error), qPrintable(path));
        }
    }
    void importsMediaAndSavesPortableProjects() {
        QTemporaryDir d, sources;
        Settings settings; auto cfg = settings.data(); cfg.downloadDir = d.path(); settings.set(cfg);
        Studio studio(&settings); QSignalSpy installed(&studio, &Studio::installed);
        put(sources.filePath("photo.png"), "fake image bytes");
        auto imported = studio.importMedia(QUrl::fromLocalFile(sources.filePath("photo.png")).toString());
        QVERIFY(!imported.isEmpty());
        auto p = document(); p["layers"] = QJsonArray{QJsonObject{{"type", "image"}, {"source", QUrl::fromLocalFile(sources.filePath("photo.png")).toString()}}};
        const auto native = studio.saveProject(p.toVariantMap());
        QVERIFY2(!native.isEmpty(), qPrintable(studio.error()));
        auto loaded = studio.loadProject(native);
        QVERIFY(!loaded.isEmpty());
        QVERIFY(loaded.value("layers").toList()[0].toMap().value("source").toString().startsWith("file:"));
        auto resaved = studio.saveProject(loaded); QVERIFY(!resaved.isEmpty());
        QVERIFY(QFile::remove(sources.filePath("photo.png")));
        QCOMPARE(classify(native).kind, Kind::Native);
        QCOMPARE(classify(imported).kind, Kind::Image);
        QVERIFY(!readNativeProject(native + "/wallpaper.json").isEmpty());
        const auto items = scanLibrary(d.path());
        QCOMPARE(std::count_if(items.begin(), items.end(), [](const auto &i) { return i.workshopId.isEmpty(); }), 3);
        QCOMPARE(installed.size(), 3);
    }
    void failedSaveDoesNotPublishPartialProject() {
        QTemporaryDir d; Settings settings; auto cfg = settings.data(); cfg.downloadDir = d.path(); settings.set(cfg);
        Studio studio(&settings);
        auto p = document(); p["layers"] = QJsonArray{QJsonObject{{"type", "image"}, {"source", "https://host/a.png"}}};
        QVERIFY(studio.saveProject(p.toVariantMap()).isEmpty());
        QVERIFY(!studio.error().isEmpty());
        QVERIFY(QDir(d.filePath("local")).entryList(QDir::Dirs | QDir::NoDotAndDotDot | QDir::Hidden).isEmpty());
    }
    // A catalogue entry whose single file is the given payload.
    static QJsonObject entry(const QString &id, const QByteArray &payload) {
        return {{"id", id}, {"title", "Clock"}, {"type", "native"}, {"author", "Someone"}, {"license", "CC0-1.0"},
                {"files", QJsonArray{QJsonObject{{"path", "wallpaper.json"}, {"url", "https://cdn.test/wallpaper.json"}, {"bytes", payload.size()},
                    {"sha256", QString::fromLatin1(QCryptographicHash::hash(payload, QCryptographicHash::Sha256).toHex())}}}}};
    }
    static QByteArray feed(const QJsonArray &entries) {
        return QJsonDocument(QJsonObject{{"version", 1}, {"wallpapers", entries}}).toJson();
    }
    void rejectsInsecureCatalog() {
        Settings settings; Catalog catalog(&settings);
        catalog.addExtra("http://example.com/catalog.json");
        QVERIFY(!catalog.busy()); QVERIFY(!catalog.extraError().isEmpty()); QVERIFY(catalog.entries().isEmpty());
        QVERIFY(settings.data().catalogUrl.isEmpty());
    }
    void badEntriesDoNotHideTheOthers() {
        const auto payload = QJsonDocument(document()).toJson();
        auto http = entry("plain-http", payload), escape = entry("escape", payload), nohash = entry("nohash", payload);
        auto edit = [](QJsonObject &e, const char *key, const QJsonValue &v) {
            auto files = e["files"].toArray(); auto f = files[0].toObject(); f[QLatin1String(key)] = v; files[0] = f; e["files"] = files;
        };
        edit(http, "url", "http://cdn.test/a.json"); edit(escape, "path", "../a.json"); edit(nohash, "sha256", "nope");
        QString error;
        const auto list = Catalog::parse(feed({http, escape, nohash, QJsonObject{{"id", "empty"}}, entry("good", payload)}), false, &error);
        QCOMPARE(list.size(), 1);
        QCOMPARE(list[0].toMap().value("id").toString(), QString("good"));
        QVERIFY(Catalog::parse("not json", false, &error).isEmpty()); QVERIFY(!error.isEmpty());
    }
    void bundledCatalogIsReadable() {
        QFile f(QStringLiteral(SOURCE_ROOT "/catalog/catalog.json")); QVERIFY(f.open(QIODevice::ReadOnly));
        const auto json = f.readAll(); QString error;
        QCOMPARE(Catalog::parse(json, false, &error).size(), QJsonDocument::fromJson(json).object().value("wallpapers").toArray().size());
        QVERIFY(error.isEmpty());
    }
    void extraCatalogIsMergedAndRemovable() {
        QTemporaryDir d; Settings settings; auto cfg = settings.data(); cfg.downloadDir = d.path(); cfg.catalogUrl.clear(); settings.set(cfg);
        MemoryNetwork network; const auto payload = QJsonDocument(document()).toJson();
        network.responses["/catalog.json"] = feed({entry("clock", payload)});
        network.responses["/mine.json"] = feed({entry("clock", payload)});
        Catalog catalog(&settings, nullptr, &network);
        catalog.refresh(); QTRY_VERIFY(!catalog.busy());
        QCOMPARE(catalog.entries().size(), 1);
        catalog.addExtra("https://mine.test/mine.json"); QTRY_VERIFY(!catalog.busy());
        QVERIFY2(catalog.extraError().isEmpty(), qPrintable(catalog.extraError()));
        QCOMPARE(catalog.entries().size(), 2);
        QVERIFY(!catalog.find("clock").isEmpty()); QCOMPARE(catalog.find("custom:clock").value("origin").toString(), QString("custom"));
        catalog.removeExtra();
        QCOMPARE(catalog.entries().size(), 1); QVERIFY(settings.data().catalogUrl.isEmpty());
    }
    void catalogInstallation_data() {
        QTest::addColumn<bool>("corrupt");
        QTest::newRow("valid") << false;
        QTest::newRow("hash-mismatch") << true;
    }
    void catalogInstallation() {
        QFETCH(bool, corrupt);
        QTemporaryDir d; Settings settings; auto cfg = settings.data(); cfg.downloadDir = d.path(); cfg.catalogUrl.clear(); settings.set(cfg);
        MemoryNetwork network;
        const auto payload = QJsonDocument(document()).toJson();
        network.responses["/catalog.json"] = feed({entry("clock", payload)});
        auto bad = payload; bad[0] = '[';
        network.responses["/wallpaper.json"] = corrupt ? bad : payload;
        Catalog catalog(&settings, nullptr, &network);
        QSignalSpy installed(&catalog, &Catalog::installed), failed(&catalog, &Catalog::installFailed);
        catalog.refresh(); QTRY_VERIFY(!catalog.busy());
        QVERIFY2(catalog.error().isEmpty(), qPrintable(catalog.error())); QCOMPARE(catalog.entries().size(), 1);
        catalog.install("clock"); QTRY_VERIFY(catalog.installing().isEmpty());
        if (corrupt) {
            QCOMPARE(failed.size(), 1); QCOMPARE(installed.size(), 0);
            QVERIFY(failed[0][1].toString().contains("SHA-256"));
            QVERIFY(QDir(d.filePath("local")).entryList(QDir::Dirs | QDir::NoDotAndDotDot | QDir::Hidden).isEmpty());
        } else {
            QCOMPARE(failed.size(), 0); QCOMPARE(installed.size(), 1);
            const auto path = installed[0][0].toString(); QCOMPARE(classify(path).kind, Kind::Native);
            QVERIFY(!readNativeProject(path + "/wallpaper.json").isEmpty());
            const auto items = scanLibrary(d.path());
            const auto it = std::find_if(items.begin(), items.end(), [](const auto &i) { return i.catalogKey == "clock"; });
            QVERIFY(it != items.end()); QCOMPARE(it->author, QString("Someone")); QCOMPARE(it->title, QString("Clock"));
        }
    }
    void readsChangelog() {
        const auto log = parseChangelog("# Changelog\nintro\n\n## 1.2.0 — 2026-01-02\n\n### Added\n\n- One **bold** thing\n- Two\n\n### Fixed\n- Three\n\n## 1.1.0\n- Loose\n");
        QCOMPARE(log.size(), 2);
        const auto first = log[0].toMap(); QCOMPARE(first["version"].toString(), QString("1.2.0")); QCOMPARE(first["date"].toString(), QString("2026-01-02"));
        const auto sections = first["sections"].toList(); QCOMPARE(sections.size(), 2);
        QCOMPARE(sections[0].toMap()["title"].toString(), QString("Added")); QCOMPARE(sections[0].toMap()["items"].toList().size(), 2);
        QCOMPARE(log[1].toMap()["version"].toString(), QString("1.1.0"));
        QCOMPARE(log[1].toMap()["sections"].toList().size(), 1);
        QFile f(QStringLiteral(SOURCE_ROOT "/CHANGELOG.md")); QVERIFY(f.open(QIODevice::ReadOnly));
        const auto real = parseChangelog(QString::fromUtf8(f.readAll()));
        QVERIFY(real.size() >= 3); QVERIFY(!real[0].toMap()["date"].toString().isEmpty());
    }
    void onboardingDoesNotRequireSteam() {
        Settings settings; auto cfg = settings.data(); cfg.steamApiKey.clear(); cfg.onboardingCompleted = true; settings.set(cfg);
        QVERIFY(!settings.needsOnboarding());
        Settings reloaded; QVERIFY(!reloaded.needsOnboarding());
    }
};
QTEST_GUILESS_MAIN(TestNative)
#include "test_native.moc"
