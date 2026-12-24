// SPDX-License-Identifier: GPL-3.0-or-later
#pragma once
#include <QDateTime>
#include <QObject>
#include <QProcess>
#include <QTemporaryDir>
#include <QVariantList>
#include <QVariantMap>
#include <map>
#include <memory>
namespace wpe {
// CPU, memory, disk, battery and network figures from /proc and /sys. Desktop independent.
class SystemStats {
public:
    QVariantMap sample();
private:
    quint64 m_total = 0, m_idle = 0, m_rx = 0, m_tx = 0;
    qint64 m_stamp = 0;
};

// Spectrum of whatever the default output is playing (PulseAudio or PipeWire, through `parec`).
class AudioSpectrum : public QObject {
    Q_OBJECT
public:
    static constexpr int Bands = 32;
    explicit AudioSpectrum(QObject *parent = nullptr);
    ~AudioSpectrum() override;
    void setEnabled(bool on);
    QVariantMap data() const { return m_data; }
    // 1024 mono samples in [-1,1] to Bands values in [0,1].
    static QVector<double> analyse(const QVector<double> &samples);
signals:
    void changed();
private:
    void consume();
    void reset();
    QProcess m_process;
    QByteArray m_buffer;
    QVariantMap m_data;
    QVector<double> m_bands;
};

// Python, Lua, JavaScript (Node) and shell widgets. These are real programs with the user's
// permissions, so one only runs after the user has approved that exact file content.
namespace trust {
QString interpreterFor(const QString &path);
QString hashOf(const QByteArray &code);
bool isTrusted(const QString &hash);
bool allow(const QString &hash);
}

class ScriptProcesses : public QObject {
    Q_OBJECT
public:
    explicit ScriptProcesses(QObject *parent = nullptr);
    ~ScriptProcesses() override;
    void setSources(const QStringList &files); // local paths; unchanged ones keep running
    void poll(const QByteArray &contextLine);  // starts approved scripts and feeds them context
    void stop();
    QVariantMap output(const QString &file) const;
    QString status(const QString &file) const;
signals:
    void changed();
private:
    struct Run {
        std::unique_ptr<QTemporaryDir> dir;
        std::unique_ptr<QProcess> process;
        QByteArray buffer;
        QVariantMap output;
        QString status, hash;
        bool finished = false;
    };
    void start(const QString &file, Run &run);
    std::map<QString, std::unique_ptr<Run>> m_runs;
};

// Upcoming events from a local .ics file, sorted by start time.
QVariantList readCalendar(const QByteArray &ics, const QDateTime &from, int days = 62);
}
