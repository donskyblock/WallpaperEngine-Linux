// SPDX-License-Identifier: GPL-3.0-or-later
// Drives the real window with a local catalogue. WPE_SHOTS=<dir> also saves a picture of every step,
// WPE_THEME picks dark or light.
#include "appcontroller.h"
#include "changelog.h"
#include "library.h"
#include "widgetruntime.h"
#include <QApplication>
#include <QImage>
#include <QJsonArray>
#include <QJsonDocument>
#include <QNetworkProxy>
#include <QNetworkReply>
#include <QQmlApplicationEngine>
#include <QQmlContext>
#include <QQmlNetworkAccessManagerFactory>
#include <QQuickItem>
#include <QQuickStyle>
#include <QQuickWindow>
#include <QtTest>
using namespace wpe;

// Serves previews from the repository instead of the website.
class LocalPreviews : public QNetworkAccessManager {
public:
    using QNetworkAccessManager::QNetworkAccessManager;
protected:
    QNetworkReply *createRequest(Operation op, const QNetworkRequest &req, QIODevice *out) override
    {
        QNetworkRequest local(req);
        local.setUrl(QUrl::fromLocalFile(QStringLiteral(SOURCE_ROOT "/catalog/official/") + req.url().fileName().remove("wpe.") + "/preview.jpg"));
        return QNetworkAccessManager::createRequest(op, local, out);
    }
};
class LocalPreviewsFactory : public QQmlNetworkAccessManagerFactory {
public:
    QNetworkAccessManager *create(QObject *parent) override { return new LocalPreviews(parent); }
};

class TestApp : public QObject {
    Q_OBJECT
    QTemporaryDir home;
    std::unique_ptr<Settings> settings;
    std::unique_ptr<WallpaperManager> manager;
    std::unique_ptr<AppController> app;
    LocalPreviewsFactory network;
    std::unique_ptr<QQmlApplicationEngine> engine;
    std::unique_ptr<QSignalSpy> warnings;
    QQuickWindow *window = nullptr;
    int shots = 0;

    void shot(const QString &name)
    {
        const auto dir = qEnvironmentVariable("WPE_SHOTS");
        if (dir.isEmpty()) return;
        QTest::qWait(450);
        window->grabWindow().save(QStringLiteral("%1/%2-%3.png").arg(dir).arg(++shots, 2, 10, QChar('0')).arg(name));
    }
    static void collect(QQuickItem *from, const QString &text, QList<QQuickItem *> &out)
    {
        for (auto *c : from->childItems()) {
            if (!c->isVisible()) continue;
            for (const char *p : {"text", "title"}) if (c->property(p).toString() == text) { out << c; break; }
            collect(c, text, out);
        }
    }
    QQuickItem *item(const QString &text)
    {
        QList<QQuickItem *> found;
        collect(window->contentItem()->parentItem() ? window->contentItem()->parentItem() : window->contentItem(), text, found);
        return found.isEmpty() ? nullptr : found.first();
    }
    void click(const QString &text, Qt::MouseButton button = Qt::LeftButton)
    {
        QTRY_VERIFY2(item(text), qPrintable("Nothing on screen says: " + text));
        auto *i = item(text);
        QTest::mouseClick(window, button, {}, i->mapToScene(QPointF(i->width() / 2, i->height() / 2)).toPoint());
        QTest::qWait(60);
    }
private slots:
    void initTestCase()
    {
        for (const char *dir : {"config", "data", "cache"}) QVERIFY(QDir(home.path()).mkpath(dir));
        qputenv("HOME", home.path().toUtf8());
        qputenv("XDG_CONFIG_HOME", home.filePath("config").toUtf8());
        qputenv("XDG_DATA_HOME", home.filePath("data").toUtf8());
        qputenv("XDG_CACHE_HOME", home.filePath("cache").toUtf8());
        QFile log(SOURCE_ROOT "/CHANGELOG.md"); QVERIFY(log.open(QIODevice::ReadOnly));
        QCoreApplication::setApplicationVersion(parseChangelog(QString::fromUtf8(log.readAll())).first().toMap().value("version").toString());
        // Nothing leaves this machine: the catalogue comes from the offline copy the app keeps.
        QNetworkProxy::setApplicationProxy(QNetworkProxy(QNetworkProxy::HttpProxy, "127.0.0.1", 1));
        QVERIFY(QDir().mkpath(home.filePath("cache/wpe-linux")));
        QVERIFY(QFile::copy(SOURCE_ROOT "/catalog/catalog.json", home.filePath("cache/wpe-linux/catalog.json")));

        settings = std::make_unique<Settings>();
        auto cfg = settings->data(); cfg.downloadDir = home.filePath("library"); cfg.onboardingCompleted = true; cfg.restoreOnStart = false; settings->set(cfg);
        manager = std::make_unique<WallpaperManager>(settings.get());
        app = std::make_unique<AppController>(settings.get(), manager.get());
        app->setTheme(qEnvironmentVariable("WPE_THEME", "dark"));
        QImage image(640, 360, QImage::Format_RGB32); image.fill(QColor("#3b5b8c")); QVERIFY(image.save(home.filePath("Blue hills.png")));
        QVERIFY(!app->studio()->importMedia(QUrl::fromLocalFile(home.filePath("Blue hills.png")).toString()).isEmpty());
        for (const auto &id : {QStringLiteral("quiet-snow"), QStringLiteral("retro-sunset")}) {
            const auto dir = home.filePath("library/local/") + id;
            QVERIFY(QDir().mkpath(dir)); QVERIFY(QFile::copy(QStringLiteral(SOURCE_ROOT "/catalog/official/%1/wallpaper.json").arg(id), dir + "/wallpaper.json"));
        }
        app->refreshLibrary();

        engine = std::make_unique<QQmlApplicationEngine>();
        warnings = std::make_unique<QSignalSpy>(engine.get(), &QQmlEngine::warnings);
        engine->addImportPath("qrc:/qt/qml");
        engine->setNetworkAccessManagerFactory(&network);
        engine->rootContext()->setContextProperty("App", app.get());
        engine->rootContext()->setContextProperty("startPage", 3);
        engine->load(QUrl::fromLocalFile(SOURCE_ROOT "/src/app/qml/Main.qml"));
        QVERIFY(!engine->rootObjects().isEmpty());
        window = qobject_cast<QQuickWindow *>(engine->rootObjects().first()); QVERIFY(window);
        QVERIFY(QTest::qWaitForWindowExposed(window));
    }
    void cleanup()
    {
        for (const auto &batch : *warnings) for (const auto &error : qvariant_cast<QList<QQmlError>>(batch[0])) QTest::qFail(qPrintable(error.toString()), __FILE__, __LINE__);
        warnings->clear();
    }
    void showsWhatsNewOnce()
    {
        QTRY_VERIFY(item("Got it")); shot("whats-new");
        click("Got it");
        QTRY_VERIFY(!item("Got it")); QVERIFY(!app->whatsNew());
        AppController again(settings.get(), manager.get()); QVERIFY(!again.whatsNew());
    }
    void browsesCommunity()
    {
        QTRY_VERIFY(item("Event Horizon")); shot("community");
        click("Event Horizon"); QTRY_VERIFY(item("Add to library")); shot("community-details");
        click("Add to library"); // offline, so this has to fail without leaving anything behind
        QTRY_VERIFY(app->catalog()->installing().isEmpty()); shot("community-failed");
        QCOMPARE(app->libraryCount(), 3);
        auto *search = window->findChild<QObject *>("communitySearch"); QVERIFY(search);
        search->setProperty("text", "aurora");
        QTRY_VERIFY(!item("Orbit Clock")); QVERIFY(item("Northern Lights"));
        search->setProperty("text", "zzz"); QTRY_VERIFY(item("Nothing matches")); shot("community-empty");
        click("Clear filters"); QTRY_VERIFY(item("Orbit Clock"));
    }
    void managesLibrary()
    {
        click("My Library"); QTRY_VERIFY(item("Blue hills"));
        // Native wallpapers have no picture yet, so the app draws them.
        QTRY_VERIFY_WITH_TIMEOUT(app->missingThumbnails().isEmpty(), 15000); shot("library");
        for (const auto &i : scanLibrary(settings->data().downloadDir)) { QImage t(i.previewPath); QVERIFY2(!t.isNull(), qPrintable(i.title)); }
        // The menu button sits on a card that applies when clicked: it must only open the menu.
        auto *card = item("Retro Sunset"); QVERIFY(card);
        const auto corner = card->mapToScene(QPointF(card->width() - 21, 21)).toPoint();
        QTest::mouseMove(window, corner - QPoint(9, -9)); QTest::mouseMove(window, corner); QTest::qWait(80); shot("library-hover"); QTest::mouseClick(window, Qt::LeftButton, {}, corner);
        QTRY_VERIFY(item("Edit in Creator")); QVERIFY(!app->applying()); QTest::keyClick(window, Qt::Key_Escape); QTRY_VERIFY(!item("Edit in Creator"));
        click("Retro Sunset", Qt::RightButton); QVERIFY(!app->applying()); QTRY_VERIFY(item("Edit in Creator")); shot("library-menu");
        click("Edit in Creator"); QTRY_VERIFY(item("Layers, top first")); shot("creator");
        click("My Library"); click("Blue hills", Qt::RightButton); click("Move to bin…");
        QTRY_VERIFY(item("Move to bin?")); shot("library-remove"); QCOMPARE(app->libraryCount(), 3);
        click("Move to bin"); QTRY_COMPARE(app->libraryCount(), 2); QTRY_VERIFY(!item("Blue hills")); QTRY_VERIFY(!item("Move to bin?"));
    }
    void savesSettings()
    {
        click("Settings"); QTRY_VERIFY(item("Appearance")); QVERIFY(!item("You have unsaved changes.")); shot("settings");
        auto *folder = window->findChild<QObject *>("downloadFolder"); QVERIFY(folder);
        const auto before = settings->data().downloadDir;
        folder->setProperty("text", home.filePath("other")); QTRY_VERIFY(item("You have unsaved changes.")); shot("settings-dirty");
        click("Revert"); QTRY_VERIFY(!item("You have unsaved changes.")); QCOMPARE(folder->property("text").toString(), before);
        folder->setProperty("text", home.filePath("other")); click("Save");
        QTRY_COMPARE(settings->data().downloadDir, home.filePath("other")); QTRY_VERIFY(!item("You have unsaved changes."));
        click("What's new"); QTRY_VERIFY(item("Close")); shot("changelog"); click("Close"); QTRY_VERIFY(!item("Close"));
        click("My Library"); QTRY_VERIFY(item("Your library is empty")); shot("library-empty");
        click("Steam Workshop"); QTRY_VERIFY(item("Open Settings")); shot("workshop");
    }
};
int main(int argc, char **argv)
{
    if (qEnvironmentVariableIsEmpty("WPE_SHOTS")) { qputenv("QT_QPA_PLATFORM", "offscreen"); qputenv("QT_QUICK_BACKEND", "software"); }
    QApplication app(argc, argv);
    if (qEnvironmentVariableIsEmpty("QT_QUICK_CONTROLS_STYLE")) { QQuickStyle::setFallbackStyle("Fusion"); QQuickStyle::setStyle("WpeStyle"); }
    registerNativeWidgets();
    TestApp test;
    return QTest::qExec(&test, argc, argv);
}
#include "test_app.moc"
