// SPDX-License-Identifier: GPL-3.0-or-later
#pragma once
#include <QDir>
#include <QJsonDocument>
#include <QJsonObject>
#include <QSaveFile>
#include <QTemporaryDir>
#include <QUuid>
// Library folders are built in a temporary directory next to their destination, then renamed into place.
namespace wpe::stage {
inline bool writeJson(const QString &path, const QJsonObject &o)
{
    QSaveFile f(path);
    return f.open(QIODevice::WriteOnly) && f.write(QJsonDocument(o).toJson()) != -1 && f.commit();
}
inline QString publish(QTemporaryDir &dir, const QString &root)
{
    const QString dest = QDir(root).filePath(QUuid::createUuid().toString(QUuid::WithoutBraces));
    if (!QDir().rename(dir.path(), dest)) return {};
    dir.setAutoRemove(false);
    return dest;
}
}
