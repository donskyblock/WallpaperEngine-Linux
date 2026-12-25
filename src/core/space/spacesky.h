// SPDX-License-Identifier: GPL-3.0-or-later
// QML side of the space sky: runs the simulation and serves the baked textures.
#pragma once
#include "spacemath.h"
#include <QElapsedTimer>
#include <QObject>
#include <QQmlParserStatus>
#include <QVariantList>
#include <QVariantMap>
#include <memory>
namespace wpe {
class SpaceSky : public QObject, public QQmlParserStatus {
    Q_OBJECT
    Q_INTERFACES(QQmlParserStatus)
    Q_PROPERTY(QVariantMap config MEMBER m_config NOTIFY configChanged)
    Q_PROPERTY(QVariantList frame READ frame NOTIFY frameChanged)
    Q_PROPERTY(QVariantMap aurora READ aurora NOTIFY configChanged)
    Q_PROPERTY(QString skyUrl READ skyUrl NOTIFY configChanged)
    Q_PROPERTY(double auroraSeconds READ auroraSeconds NOTIFY frameChanged)
public:
    explicit SpaceSky(QObject *parent = nullptr);
    void classBegin() override {}
    void componentComplete() override;
    QVariantList frame() const;
    QVariantMap aurora() const;
    QString skyUrl() const;
    double auroraSeconds() const { return m_auroraSeconds; }
    Q_INVOKABLE void advance(); // moves on by the real time since the last call
signals:
    void configChanged();
    void frameChanged();
private:
    double number(const char *key, double fallback, double low, double high) const;
    space::Look look() const;
    space::AuroraSettings settings() const;
    void write();
    QVariantMap m_config;
    space::SpaceSim m_sim{7};
    std::array<float, space::SimFloats> m_frame{};
    QElapsedTimer m_clock;
    double m_auroraSeconds = 300;
    bool m_complete = false;
};
}
