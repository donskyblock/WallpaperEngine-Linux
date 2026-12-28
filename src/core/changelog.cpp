// SPDX-License-Identifier: GPL-3.0-or-later
#include "changelog.h"
#include <QRegularExpression>
#include <QVariantMap>
namespace wpe {
QVariantList parseChangelog(const QString &markdown)
{
    static const QRegularExpression heading("^## +\\[?v?(\\d[\\w.\\-]*)\\]?(?:\\s*[-\\x{2013}\\x{2014}(]+\\s*([\\d-]+)\\)?)?\\s*$");
    static const QRegularExpression link("\\[([^\\]]+)\\]\\([^)]*\\)");
    QVariantList versions, sections;
    QVariantMap version, section;
    QStringList items;
    auto endSection = [&] { if (!items.isEmpty()) { section["items"] = items; sections << section; } items.clear(); section.clear(); };
    auto endVersion = [&] { endSection(); if (!sections.isEmpty()) { version["sections"] = sections; versions << version; } sections.clear(); version.clear(); };
    endVersion();
    bool open = false; // the previous line belongs to an item
    for (QString line : markdown.split('\n')) {
        const bool indented = line.startsWith("  ");
        line = line.trimmed();
        if (const auto m = heading.match(line); m.hasMatch()) { endVersion(); version["version"] = m.captured(1); version["date"] = m.captured(2); open = false; }
        else if (line.startsWith("### ")) { endSection(); section["title"] = line.mid(4).trimmed(); open = false; }
        else if (line.startsWith("- ") || line.startsWith("* ")) { items << line.mid(2).trimmed().replace(link, "\\1").remove('`').remove("**"); open = true; }
        else if (open && indented && !line.isEmpty()) items.last() += ' ' + QString(line).replace(link, "\\1").remove('`').remove("**");
        else open = false;
    }
    endVersion();
    return versions;
}
}
