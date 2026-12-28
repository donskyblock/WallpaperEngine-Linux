// SPDX-License-Identifier: GPL-3.0-or-later
#pragma once
#include "settings.h"
#include <QJsonObject>
#include <QNetworkAccessManager>
#include <QNetworkReply>
#include <QPointer>
#include <QTemporaryDir>
#include <QUrl>
#include <QVariantList>
#include <functional>
#include <memory>
namespace wpe {
// Community wallpapers: the project's catalogue plus, if the user adds one, a catalogue of their own.
// Catalogues hold metadata only. Files come from each creator's hosting and must match a pinned size and SHA-256.
class Catalog : public QObject {
    Q_OBJECT
    // Catalogue entries plus "key" (unique across catalogues), "origin" (official | community | custom),
    // "previewUrl" and "totalBytes".
    Q_PROPERTY(QVariantList entries READ entries NOTIFY changed)
    Q_PROPERTY(bool busy READ busy NOTIFY changed)
    Q_PROPERTY(QString error READ error NOTIFY changed)
    Q_PROPERTY(QString extraUrl READ extraUrl NOTIFY changed)
    Q_PROPERTY(QString extraError READ extraError NOTIFY changed)
    Q_PROPERTY(QString installing READ installing NOTIFY progressChanged)
    Q_PROPERTY(double progress READ progress NOTIFY progressChanged)
public:
    static constexpr auto kUrl = "https://wpe.donsb.xyz/catalog.json";
    static constexpr auto kSourceFile = ".wpe-source.json"; // which entry a library folder came from
    explicit Catalog(Settings *settings, QObject *parent = nullptr, QNetworkAccessManager *network = nullptr);

    QVariantList entries() const { return m_main + m_extra; }
    bool busy() const { return m_loading > 0; }
    QString error() const { return m_error; }
    QString extraUrl() const { return m_settings->data().catalogUrl; }
    QString extraError() const { return m_extraError; }
    QString installing() const { return m_installing; }
    double progress() const { return m_progress; }

    Q_INVOKABLE void refresh();
    Q_INVOKABLE void addExtra(const QString &url);
    Q_INVOKABLE void removeExtra();
    Q_INVOKABLE void install(const QString &key);
    Q_INVOKABLE void cancelInstall();
    QVariantMap find(const QString &key) const;

    // Bad entries are left out, so one mistake cannot take the whole catalogue down.
    static QVariantList parse(const QByteArray &json, bool custom, QString *error);
signals:
    void changed();
    void progressChanged();
    void loaded();
    void installed(QString path, QString key);
    void installFailed(QString key, QString error);
private:
    struct Job {
        QJsonObject entry;
        std::unique_ptr<QTemporaryDir> dir;
        QString key, root;
        qint64 total = 0, done = 0;
    };
    using Done = std::function<void(QByteArray, QString)>;
    QNetworkReply *fetch(const QUrl &url, qint64 limit, Done done);
    void loadExtra(const QString &url, bool remember);
    void finishLoading();
    void next(int file);
    void finishInstall();
    void failInstall(const QString &error);

    Settings *m_settings;
    QNetworkAccessManager m_ownedNetwork;
    QNetworkAccessManager *m_network;
    QVariantList m_main, m_extra;
    int m_loading = 0;
    QString m_error, m_extraError, m_installing;
    double m_progress = 0;
    std::unique_ptr<Job> m_job;
    QPointer<QNetworkReply> m_reply;
};
}
