// SPDX-License-Identifier: GPL-3.0-or-later
#include "providers.h"
#include <QCryptographicHash>
#include <QDateTime>
#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QJsonDocument>
#include <QJsonObject>
#include <QRegularExpression>
#include <QSaveFile>
#include <QStandardPaths>
#include <QStorageInfo>
#include <QTimeZone>
#include <algorithm>
#include <cmath>
#include <complex>
#include <numbers>

namespace wpe {
namespace {
QByteArray slurp(const QString &path, qint64 limit = 65536) {
    QFile f(path);
    return f.open(QIODevice::ReadOnly) ? f.read(limit) : QByteArray();
}
}

QVariantMap SystemStats::sample() {
    QVariantMap out;
    const auto cpu = slurp("/proc/stat").split('\n').value(0).simplified().split(' ');
    if (cpu.size() > 5) {
        quint64 total = 0;
        for (int i = 1; i < cpu.size() && i < 9; ++i) total += cpu[i].toULongLong();
        const quint64 idle = cpu[4].toULongLong() + cpu[5].toULongLong();
        const double dt = double(total - m_total), di = double(idle - m_idle);
        out["cpu"] = m_total && dt > 0 ? std::clamp(1.0 - di / dt, 0.0, 1.0) : 0.0;
        m_total = total; m_idle = idle;
    }
    double memTotal = 0, memAvailable = 0;
    for (const auto &line : slurp("/proc/meminfo").split('\n')) {
        const auto parts = line.simplified().split(' ');
        if (parts.value(0) == "MemTotal:") memTotal = parts.value(1).toDouble();
        if (parts.value(0) == "MemAvailable:") memAvailable = parts.value(1).toDouble();
    }
    out["memory"] = memTotal > 0 ? 1.0 - memAvailable / memTotal : 0.0;
    const QStorageInfo disk(QDir::homePath());
    out["disk"] = disk.bytesTotal() > 0 ? 1.0 - double(disk.bytesAvailable()) / double(disk.bytesTotal()) : 0.0;
    const QDir power("/sys/class/power_supply");
    for (const auto &name : power.entryList(QDir::Dirs | QDir::NoDotAndDotDot)) {
        const auto dir = power.filePath(name);
        if (slurp(dir + "/type").trimmed() != "Battery" || slurp(dir + "/scope").trimmed() == "Device") continue;
        out["battery"] = slurp(dir + "/capacity").trimmed().toDouble() / 100.0;
        out["charging"] = slurp(dir + "/status").trimmed() == "Charging";
        break;
    }
    quint64 rx = 0, tx = 0;
    for (const auto &line : slurp("/proc/net/dev").split('\n')) {
        const int colon = line.indexOf(':');
        if (colon < 0 || line.left(colon).trimmed() == "lo") continue;
        const auto fields = line.mid(colon + 1).simplified().split(' ');
        rx += fields.value(0).toULongLong(); tx += fields.value(8).toULongLong();
    }
    const qint64 now = QDateTime::currentMSecsSinceEpoch();
    const double seconds = m_stamp ? (now - m_stamp) / 1000.0 : 0;
    out["download"] = seconds > 0 && rx >= m_rx ? (rx - m_rx) / seconds : 0.0;
    out["upload"] = seconds > 0 && tx >= m_tx ? (tx - m_tx) / seconds : 0.0;
    m_rx = rx; m_tx = tx; m_stamp = now;
    return out;
}

QVector<double> AudioSpectrum::analyse(const QVector<double> &samples) {
    constexpr int N = 1024;
    QVector<double> bands(Bands, 0.0);
    if (samples.size() < N) return bands;
    std::vector<std::complex<double>> a(N);
    for (int i = 0; i < N; ++i) a[i] = samples[i] * (0.5 - 0.5 * std::cos(2 * std::numbers::pi * i / (N - 1)));
    for (int i = 1, j = 0; i < N; ++i) {
        int bit = N >> 1;
        for (; j & bit; bit >>= 1) j ^= bit;
        j ^= bit;
        if (i < j) std::swap(a[i], a[j]);
    }
    for (int len = 2; len <= N; len <<= 1) {
        const auto step = std::polar(1.0, -2 * std::numbers::pi / len);
        for (int i = 0; i < N; i += len) {
            std::complex<double> w(1);
            for (int k = 0; k < len / 2; ++k, w *= step) {
                const auto u = a[i + k], v = a[i + k + len / 2] * w;
                a[i + k] = u + v; a[i + k + len / 2] = u - v;
            }
        }
    }
    int low = 1; // logarithmic bands over bins 1..N/2
    for (int b = 0; b < Bands; ++b) {
        const int high = std::max(low + 1, int(std::round(std::pow(N / 2.0, double(b + 1) / Bands))));
        double peak = 0;
        for (int k = low; k < high && k < N / 2; ++k) peak = std::max(peak, std::abs(a[k]) / (N / 4.0));
        bands[b] = std::clamp((20 * std::log10(peak + 1e-9) + 60) / 60, 0.0, 1.0);
        low = high;
    }
    return bands;
}
AudioSpectrum::AudioSpectrum(QObject *parent) : QObject(parent), m_bands(Bands, 0.0) {
    connect(&m_process, &QProcess::readyReadStandardOutput, this, &AudioSpectrum::consume);
    connect(&m_process, &QProcess::errorOccurred, this, [this] { reset(); });
    connect(&m_process, &QProcess::finished, this, [this] { reset(); });
    reset();
}
AudioSpectrum::~AudioSpectrum() { m_process.disconnect(this); setEnabled(false); }
void AudioSpectrum::reset() {
    QVariantList zero(Bands, 0.0);
    m_data = {{"available", false}, {"level", 0.0}, {"bass", 0.0}, {"bands", zero}};
    emit changed();
}
void AudioSpectrum::setEnabled(bool on) {
    if (!on) {
        if (m_process.state() != QProcess::NotRunning) { m_process.kill(); m_process.waitForFinished(500); }
        m_buffer.clear();
        return;
    }
    if (m_process.state() != QProcess::NotRunning) return;
    const auto parec = QStandardPaths::findExecutable("parec");
    if (parec.isEmpty()) return;
    m_process.start(parec, {"--device=@DEFAULT_MONITOR@", "--format=s16le", "--rate=44100", "--channels=1", "--latency-msec=30", "--raw"});
}
void AudioSpectrum::consume() {
    m_buffer += m_process.readAllStandardOutput();
    constexpr int bytes = 2048;
    if (m_buffer.size() < bytes) return;
    // Only the newest window matters; stale audio is dropped so the picture never lags.
    const auto window = m_buffer.right(bytes);
    m_buffer.clear();
    QVector<double> samples(1024);
    double energy = 0;
    const auto *d = reinterpret_cast<const uchar *>(window.constData());
    for (int i = 0; i < 1024; ++i) {
        samples[i] = qint16(d[2 * i] | (d[2 * i + 1] << 8)) / 32768.0;
        energy += samples[i] * samples[i];
    }
    const auto next = analyse(samples);
    QVariantList list;
    for (int i = 0; i < Bands; ++i) { m_bands[i] = std::max(next[i], m_bands[i] * 0.82); list << m_bands[i]; }
    double bass = 0;
    for (int i = 0; i < 6; ++i) bass += m_bands[i] / 6;
    m_data = {{"available", true}, {"level", std::min(1.0, std::sqrt(energy / 1024) * 3)}, {"bass", bass}, {"bands", list}};
    emit changed();
}

namespace trust {
static QString storePath() { return QStandardPaths::writableLocation(QStandardPaths::GenericConfigLocation) + "/wpe-linux/trusted-scripts.json"; }
QString interpreterFor(const QString &path) {
    const auto ext = QFileInfo(path).suffix().toLower();
    return ext == "py" ? "python3" : ext == "lua" ? "lua" : ext == "js" || ext == "mjs" ? "node" : ext == "sh" ? "bash" : QString();
}
QString hashOf(const QByteArray &code) { return QString::fromLatin1(QCryptographicHash::hash(code, QCryptographicHash::Sha256).toHex()); }
bool isTrusted(const QString &hash) { return QJsonDocument::fromJson(slurp(storePath(), 1 << 20)).object().contains(hash); }
bool allow(const QString &hash) {
    auto o = QJsonDocument::fromJson(slurp(storePath(), 1 << 20)).object();
    o[hash] = QDateTime::currentDateTimeUtc().toString(Qt::ISODate);
    QDir().mkpath(QFileInfo(storePath()).absolutePath());
    QSaveFile f(storePath());
    return f.open(QIODevice::WriteOnly) && f.write(QJsonDocument(o).toJson()) > 0 && f.commit();
}
}

ScriptProcesses::ScriptProcesses(QObject *parent) : QObject(parent) {}
ScriptProcesses::~ScriptProcesses() { blockSignals(true); stop(); }
void ScriptProcesses::stop() {
    for (auto &[file, run] : m_runs) {
        if (run->process) {
            run->process->disconnect(this);
            run->process->kill();
            run->process->waitForFinished(300);
            run->process.reset();
        }
        run->finished = false;
    }
}
void ScriptProcesses::setSources(const QStringList &files) {
    for (auto it = m_runs.begin(); it != m_runs.end();) {
        if (files.contains(it->first)) { ++it; continue; }
        if (it->second->process) { it->second->process->disconnect(this); it->second->process->kill(); it->second->process->waitForFinished(300); }
        it = m_runs.erase(it);
    }
    for (const auto &file : files)
        if (!m_runs.count(file) && m_runs.size() < 8) m_runs[file] = std::make_unique<Run>();
}
QVariantMap ScriptProcesses::output(const QString &file) const { auto it = m_runs.find(file); return it == m_runs.end() ? QVariantMap() : it->second->output; }
QString ScriptProcesses::status(const QString &file) const { auto it = m_runs.find(file); return it == m_runs.end() ? QString() : it->second->status; }
void ScriptProcesses::poll(const QByteArray &line) {
    for (auto &[file, run] : m_runs) {
        if (!run->process && !run->finished) start(file, *run);
        // A script that never reads stdin must not grow our write buffer without bound.
        if (run->process && run->process->state() == QProcess::Running && run->process->bytesToWrite() < 65536) run->process->write(line + '\n');
    }
}
void ScriptProcesses::start(const QString &file, Run &run) {
    const auto code = slurp(file, 262144);
    const auto program = QStandardPaths::findExecutable(trust::interpreterFor(file));
    QString status;
    if (code.isEmpty()) status = "Cannot read script.";
    else if (!trust::isTrusted(trust::hashOf(code))) status = "Script not allowed yet. Review it in Creator.";
    else if (program.isEmpty()) status = trust::interpreterFor(file) + " is not installed.";
    if (!status.isEmpty()) { if (run.status != status) { run.status = status; emit changed(); } return; }
    // Run a private copy: what executes is exactly what was approved, and files shipped next to
    // the script (a fake json.py, say) cannot be imported.
    run.dir = std::make_unique<QTemporaryDir>();
    const auto copy = run.dir->filePath("widget." + QFileInfo(file).suffix().toLower());
    QFile out(copy);
    if (!out.open(QIODevice::WriteOnly) || out.write(code) != code.size()) { run.status = "Cannot prepare script."; return; }
    out.close();
    run.status.clear();
    run.process = std::make_unique<QProcess>();
    auto *p = run.process.get();
    p->setWorkingDirectory(run.dir->path());
    p->setStandardErrorFile(QProcess::nullDevice());
    auto env = QProcessEnvironment::systemEnvironment();
    env.insert("PYTHONUNBUFFERED", "1");
    p->setProcessEnvironment(env);
    Run *r = &run;
    connect(p, &QProcess::readyReadStandardOutput, this, [this, r, p] {
        r->buffer += p->readAllStandardOutput();
        if (r->buffer.size() > 65536) r->buffer = r->buffer.right(65536);
        const int end = r->buffer.lastIndexOf('\n');
        if (end < 0) return;
        const int begin = r->buffer.lastIndexOf('\n', end - 1) + 1; // newest complete line wins
        const auto text = r->buffer.mid(begin, end - begin).trimmed();
        r->buffer.remove(0, end + 1);
        const auto json = QJsonDocument::fromJson(text);
        r->output = json.isObject() ? json.object().toVariantMap() : QVariantMap{{"text", QString::fromUtf8(text).left(8192)}};
        emit changed();
    });
    connect(p, &QProcess::finished, this, [this, r](int code) {
        r->finished = true;
        if (code != 0) r->status = QString("Script exited with code %1.").arg(code);
        emit changed();
    });
    p->start(program, {copy});
}

QVariantList readCalendar(const QByteArray &ics, const QDateTime &from, int days) {
    QByteArray text = ics.left(2 * 1024 * 1024);
    text.replace("\r\n", "\n"); text.replace("\n ", ""); text.replace("\n\t", "");
    const QDateTime to = from.addDays(days);
    const QDateTime dayStart(from.date(), QTime(0, 0));
    QList<QPair<QDateTime, QVariantMap>> found;
    QDateTime start; QString summary, rule; bool inEvent = false, allDay = false;
    auto add = [&](const QDateTime &when) {
        if (when < (allDay ? dayStart : from) || when > to || found.size() >= 500) return;
        found.append({when, {{"title", summary}, {"date", when.date().toString(Qt::ISODate)},
                             {"time", allDay ? QString() : when.time().toString("HH:mm")}, {"timestamp", when.toMSecsSinceEpoch()}}});
    };
    for (const auto &raw : text.split('\n')) {
        const auto line = QString::fromUtf8(raw);
        if (line == "BEGIN:VEVENT") { inEvent = true; start = {}; summary.clear(); rule.clear(); continue; }
        if (!inEvent) continue;
        const int colon = line.indexOf(':');
        const auto key = line.left(colon).section(';', 0, 0), value = line.mid(colon + 1);
        if (key == "SUMMARY") summary = QString(value).replace("\\,", ",").replace("\\;", ";").replace("\\n", " ").left(200);
        else if (key == "RRULE") rule = value;
        else if (key == "DTSTART") {
            allDay = value.size() == 8;
            if (allDay) start = QDateTime(QDate::fromString(value, "yyyyMMdd"), QTime(0, 0));
            else {
                start = QDateTime::fromString(value.left(15), "yyyyMMdd'T'HHmmss");
                if (value.endsWith('Z')) { start.setTimeZone(QTimeZone::utc()); start = start.toLocalTime(); }
                else if (const auto tz = line.left(colon).section("TZID=", 1).section(';', 0, 0); !tz.isEmpty() && QTimeZone(tz.toUtf8()).isValid()) {
                    start.setTimeZone(QTimeZone(tz.toUtf8())); start = start.toLocalTime();
                }
            }
        } else if (key == "END" && value == "VEVENT") {
            inEvent = false;
            if (!start.isValid()) continue;
            QMap<QString, QString> r;
            for (const auto &part : rule.split(';', Qt::SkipEmptyParts)) r[part.section('=', 0, 0)] = part.section('=', 1);
            const auto freq = r.value("FREQ");
            if (freq.isEmpty()) { add(start); continue; }
            const int interval = std::max(1, r.value("INTERVAL", "1").toInt());
            const int count = r.value("COUNT").toInt();
            const QDate until = QDate::fromString(r.value("UNTIL").left(8), "yyyyMMdd");
            static const QStringList week{"MO", "TU", "WE", "TH", "FR", "SA", "SU"};
            const auto byDay = r.value("BYDAY").split(',', Qt::SkipEmptyParts);
            int made = 0;
            for (int step = 0; step < 20000; ++step) {
                QDate date;
                if (freq == "DAILY") date = start.date().addDays(qint64(step) * interval);
                else if (freq == "WEEKLY" && byDay.isEmpty()) date = start.date().addDays(qint64(step) * 7 * interval);
                else if (freq == "WEEKLY") {
                    date = start.date().addDays(step);
                    const auto weeks = (step + start.date().dayOfWeek() - 1) / 7;
                    if (weeks % interval || !byDay.contains(week[date.dayOfWeek() - 1])) { if (date > to.date()) break; continue; }
                } else if (freq == "MONTHLY") date = start.date().addMonths(step * interval);
                else if (freq == "YEARLY") date = start.date().addYears(step * interval);
                else break;
                if (date > to.date() || (until.isValid() && date > until) || (count && made >= count)) break;
                ++made;
                add(QDateTime(date, start.time()));
            }
        }
    }
    std::stable_sort(found.begin(), found.end(), [](const auto &a, const auto &b) { return a.first < b.first; });
    QVariantList out;
    for (const auto &e : std::as_const(found)) out << e.second;
    return out.mid(0, 100);
}
}
