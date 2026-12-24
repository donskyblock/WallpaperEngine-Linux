// SPDX-License-Identifier: GPL-3.0-or-later
#pragma once
#include <QNetworkAccessManager>
#include <QObject>
#include <QTemporaryDir>
#include <QTimer>
#include <QUrl>
#include <memory>
namespace wpe {
// Updates from GitHub releases made by release-maker.sh.
class Updater : public QObject {
    Q_OBJECT
    // idle | checking | current | available | downloading | ready | installing | installed | error
    Q_PROPERTY(QString state READ state NOTIFY changed)
    Q_PROPERTY(QString latest READ latest NOTIFY changed)
    Q_PROPERTY(QString message READ message NOTIFY changed)
    Q_PROPERTY(QString notes READ notes NOTIFY changed)
    Q_PROPERTY(QString pageUrl READ pageUrl NOTIFY changed)
    Q_PROPERTY(double progress READ progress NOTIFY changed)
    Q_PROPERTY(bool canInstall READ canInstall NOTIFY changed)
    Q_PROPERTY(bool automatic READ automatic WRITE setAutomatic NOTIFY changed)
public:
    struct Release { QString version, archiveName, notes, page; QUrl archive, sums; bool valid() const { return !version.isEmpty(); } };
    explicit Updater(QObject *parent = nullptr);
    static Release parseRelease(const QByteArray &json, const QString &arch);
    static bool newer(const QString &candidate, const QString &current);
    static QString checksumFor(const QByteArray &sums, const QString &name);

    QString state() const { return m_state; }
    QString latest() const { return m_release.version; }
    QString message() const { return m_message; }
    QString notes() const { return m_release.notes; }
    QString pageUrl() const { return m_release.page; }
    double progress() const { return m_progress; }
    bool canInstall() const;
    bool automatic() const;
    void setAutomatic(bool on);
    Q_INVOKABLE void check();
    Q_INVOKABLE void download();
    Q_INVOKABLE void install();
    Q_INVOKABLE void restart() { emit restartRequested(); }
signals:
    void changed();
    void restartRequested();
private:
    void set(const QString &state, const QString &message = {});
    void get(const QUrl &url, qint64 limit, std::function<void(QByteArray, QString)> done);
    static QString prefix();
    QNetworkAccessManager m_network;
    QTimer m_daily;
    std::unique_ptr<QTemporaryDir> m_dir;
    Release m_release;
    QString m_state = "idle", m_message, m_file, m_hash;
    double m_progress = 0;
};
}
