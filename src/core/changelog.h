// SPDX-License-Identifier: GPL-3.0-or-later
#pragma once
#include <QString>
#include <QVariantList>
namespace wpe {
// CHANGELOG.md, or the body of a GitHub release, as [{version, date, sections: [{title, items: [text]}]}].
// Text outside "## version", "### section" and "- item" lines is ignored.
QVariantList parseChangelog(const QString &markdown);
}
