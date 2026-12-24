// SPDX-License-Identifier: GPL-3.0-or-later
#pragma once
#include "providers.h"
#include <QUrl>
#include <QObject>
#include <QVariantList>
#include <QVariantMap>
#include <QTimer>
#include <QSet>
#include <QElapsedTimer>
#include <memory>
namespace wpe {
class WidgetDataSources : public QObject {
    Q_OBJECT
public:
    explicit WidgetDataSources(QObject *parent = nullptr);
    void configure(const QVariantMap &document);
    void refresh();
    QVariantMap media() const { return m_media; }
    QVariantMap values() const { return m_values; }
signals:
    void changed();
private:
    QVariantList m_sources;
    QVariantMap m_media, m_values;
    bool m_mediaEnabled = false, m_mediaPending = false;
    QSet<QString> m_pending;
    quint64 m_generation = 0;
};

class WidgetRuntime : public QObject {
    Q_OBJECT
    Q_PROPERTY(QVariantMap document READ document WRITE setDocument NOTIFY documentChanged)
    Q_PROPERTY(QVariantList frames READ frames NOTIFY framesChanged)
    Q_PROPERTY(QStringList errors READ errors NOTIFY errorsChanged)
    Q_PROPERTY(bool active READ active WRITE setActive NOTIFY activeChanged)
    Q_PROPERTY(qreal surfaceWidth MEMBER m_width)
    Q_PROPERTY(qreal surfaceHeight MEMBER m_height)
    Q_PROPERTY(QUrl baseUrl MEMBER m_base NOTIFY baseUrlChanged)
    Q_PROPERTY(QVariantMap media READ media NOTIFY dataChanged)
    Q_PROPERTY(QVariantMap system READ system NOTIFY systemChanged)
    Q_PROPERTY(QVariantMap audio READ audio NOTIFY audioChanged)
    Q_PROPERTY(QVariantList processes READ processes NOTIFY processesChanged)
    Q_PROPERTY(QVariantList calendars READ calendars NOTIFY systemChanged)
public:
    explicit WidgetRuntime(QObject *parent = nullptr);
    ~WidgetRuntime() override;
    QVariantMap document() const { return m_document; }
    void setDocument(const QVariantMap &document);
    QVariantList frames() const { return m_frames; }
    QStringList errors() const { return m_errors; }
    bool active() const { return m_active; }
    void setActive(bool active);
    Q_INVOKABLE void setPointer(qreal x, qreal y, bool inside, bool pressed);
    Q_INVOKABLE void tick();
    QVariantMap media() const { return m_data.media(); }
    QVariantMap system() const { return m_system; }
    QVariantMap audio() const { return m_audio.data(); }
    QVariantList processes() const; // per layer: {output, status}
    QVariantList calendars() const { return m_calendars; } // per layer: events
signals:
    void documentChanged();
    void framesChanged();
    void errorsChanged();
    void activeChanged();
    void baseUrlChanged();
    void dataChanged();
    void systemChanged();
    void audioChanged();
    void processesChanged();
private:
    void configureProviders();
    void refreshProviders();
    QString localSource(const QVariantMap &layer) const;
    struct Private;
    std::unique_ptr<Private> d;
    WidgetDataSources m_data;
    QTimer m_timer, m_dataTimer;
    QElapsedTimer m_elapsed;
    QVariantMap m_document, m_pointer;
    QVariantList m_frames;
    QStringList m_errors;
    bool m_active = true;
    bool m_pointerEnabled = false;
    QUrl m_base;
    QVariantMap m_system;
    QVariantList m_calendars;
    qint64 m_calendarDay = 0; // 0 when no calendar layer exists
    SystemStats m_stats;
    AudioSpectrum m_audio;
    ScriptProcesses m_processes;
    bool m_needAudio = false, m_needSystem = false, m_needProviders = false;
    qreal m_width = 1920, m_height = 1080;
    qint64 m_lastFrame = 0;
};
void registerNativeWidgets();
}
