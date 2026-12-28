// SPDX-License-Identifier: GPL-3.0-or-later
#pragma once
#include "settings.h"
#include <QVariantMap>
namespace wpe {
// Imports media and saves Creator projects into the library.
class Studio : public QObject {
    Q_OBJECT
    Q_PROPERTY(QString error READ error NOTIFY changed)
public:
    explicit Studio(Settings *settings, QObject *parent = nullptr);
    QString error() const { return m_error; }
    Q_INVOKABLE QString importMedia(const QString &url);
    Q_INVOKABLE QVariantMap loadProject(const QString &url);
    Q_INVOKABLE QString saveProject(const QVariantMap &project);
    Q_INVOKABLE QString readScript(const QString &url) const;
    Q_INVOKABLE bool scriptAllowed(const QString &url) const;
    Q_INVOKABLE bool allowScript(const QString &url, const QString &reviewedCode);
signals:
    void changed();
    void installed(QString path);
private:
    QString root() const;
    void fail(const QString &error);
    Settings *m_settings;
    QString m_error;
};
}
