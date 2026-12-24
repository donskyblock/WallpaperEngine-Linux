// SPDX-License-Identifier: GPL-3.0-or-later
#include "nativeproject.h"
#include "providers.h"
#include "updater.h"
#include <QDateTime>
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>
#include <QtTest>
#include <cmath>
#include <numbers>
using namespace wpe;
class TestElements : public QObject {
    Q_OBJECT
private slots:
    void updaterReadsVersionFromAssetNotTag() {
        auto asset = [](const char *name, const char *url) { return QJsonValue(QJsonObject{{"name", name}, {"browser_download_url", url}}); };
        const QByteArray json = QJsonDocument(QJsonObject{{"tag_name", "V1"}, {"assets", QJsonArray{
            asset("wpe-linux-0.4.0-linux-x86_64.tar.gz", "https://github.com/a/b/x.tar.gz"),
            asset("wpe-linux-0.4.0-SHA256SUMS", "https://github.com/a/b/SUMS")}}}).toJson();
        const auto r = Updater::parseRelease(json, "x86_64");
        QCOMPARE(r.version, "0.4.0");
        QVERIFY(Updater::newer(r.version, "0.3.0"));
        QVERIFY(!Updater::newer("0.3.0", "0.3.0"));
        QVERIFY(Updater::newer("0.10.0", "0.9.0"));
        QVERIFY(!Updater::parseRelease(json, "aarch64").valid());
        QVERIFY(!Updater::parseRelease(QByteArray(json).replace("https://github.com", "https://evil.example"), "x86_64").valid());
        const auto hash = QByteArray(64, 'a');
        QCOMPARE(Updater::checksumFor(hash + "  file.tar.gz\n", "file.tar.gz"), QString::fromLatin1(hash));
        QVERIFY(Updater::checksumFor(hash + "  other\n", "file.tar.gz").isEmpty());
    }
    void calendarExpandsRepeats() {
        const QByteArray ics = "BEGIN:VEVENT\r\nDTSTART;VALUE=DATE:20200105\r\nRRULE:FREQ=YEARLY\r\nSUMMARY:Birthday\r\nEND:VEVENT\r\n"
                               "BEGIN:VEVENT\r\nDTSTART:20261228T090000\r\nRRULE:FREQ=WEEKLY;BYDAY=MO,WE;COUNT=3\r\nSUMMARY:Stand\r\n up\r\nEND:VEVENT\r\n";
        const auto events = readCalendar(ics, QDateTime(QDate(2026, 12, 24), QTime(12, 0)), 30);
        QCOMPARE(events.size(), 4);
        QCOMPARE(events[0].toMap().value("date").toString(), "2026-12-28");
        QCOMPARE(events[0].toMap().value("title").toString(), "Standup");
        QCOMPARE(events[1].toMap().value("date").toString(), "2026-12-30");
        QCOMPARE(events[3].toMap().value("title").toString(), "Birthday");
    }
    void spectrumFindsATone() {
        QVector<double> tone(1024);
        for (int i = 0; i < 1024; ++i) tone[i] = 0.8 * std::sin(2 * std::numbers::pi * 100 * i / 1024);
        const auto bands = AudioSpectrum::analyse(tone);
        QVERIFY(*std::max_element(bands.begin(), bands.end()) > 0.8);
        QVERIFY(bands.first() < 0.3);
        for (double v : AudioSpectrum::analyse(QVector<double>(1024, 0.0))) QCOMPARE(v, 0.0);
    }
    void formatGatesNewElementsAndAssets() {
        auto doc = [](int version, const QJsonObject &layer) {
            return QJsonObject{{"format", "wpe-native"}, {"version", version}, {"title", "t"}, {"layers", QJsonArray{layer}}};
        };
        QString error;
        QVERIFY(validateNativeProject(doc(3, {{"type", "visualizer"}}), {}, &error, false));
        QVERIFY(!validateNativeProject(doc(2, {{"type", "visualizer"}}), {}, &error, false));
        QVERIFY(!validateNativeProject(doc(3, {{"type", "process"}, {"source", "../x.py"}}), {}, &error, false));
        QVERIFY(!validateNativeProject(doc(3, {{"type", "process"}, {"source", "x.exe"}}), {}, &error, false));
        QVERIFY(!validateNativeProject(doc(3, {{"type", "text"}, {"fontFile", "/etc/f.ttf"}}), {}, &error, false));
    }
    void scriptsNeedApprovalAndCannotImportNeighbours() {
        if (trust::interpreterFor("a.py").isEmpty() || QStandardPaths::findExecutable("python3").isEmpty()) QSKIP("python3 missing");
        QTemporaryDir dir;
        const QByteArray code = "import json\nprint(json.dumps({'text': 'hi'}), flush=True)\n";
        QFile script(dir.filePath("w.py")); QVERIFY(script.open(QIODevice::WriteOnly)); script.write(code); script.close();
        QFile evil(dir.filePath("json.py")); QVERIFY(evil.open(QIODevice::WriteOnly)); evil.write("raise SystemExit(7)\n"); evil.close();
        ScriptProcesses run;
        run.setSources({script.fileName()});
        run.poll("{}");
        QVERIFY(run.status(script.fileName()).contains("not allowed"));
        QVERIFY(trust::allow(trust::hashOf(code)));
        run.poll("{}");
        QTRY_COMPARE_WITH_TIMEOUT(run.output(script.fileName()).value("text").toString(), "hi", 5000);
    }
};
int main(int argc, char **argv) {
    QTemporaryDir config; qputenv("XDG_CONFIG_HOME", config.path().toUtf8());
    QCoreApplication app(argc, argv); TestElements t; return QTest::qExec(&t, argc, argv);
}
#include "test_elements.moc"
