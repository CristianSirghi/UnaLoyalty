#include "localcache.h"

#include <QDebug>
#include <QDir>
#include <QFile>
#include <QJsonDocument>
#include <QJsonObject>
#include <QSaveFile>
#include <QStandardPaths>

namespace {

const auto kSavedAtKey = QStringLiteral("savedAt");
const auto kDataKey = QStringLiteral("data");

QString folder()
{
    return QStandardPaths::writableLocation(QStandardPaths::AppDataLocation)
           + QStringLiteral("/localcache");
}

QString filePath(const QString &name)
{
    return folder() + u'/' + name + QStringLiteral(".json");
}

} // namespace

void LocalCache::save(const QString &name, const QJsonValue &data)
{
    const QJsonObject entry{
        {kSavedAtKey, QDateTime::currentDateTimeUtc().toString(Qt::ISODate)},
        {kDataKey, data},
    };

    // QSaveFile: scrie alături și înlocuiește la sfârșit. Dacă aplicația e oprită la mijloc,
    // rămâne fișierul vechi, întreg.
    QDir().mkpath(folder());
    QSaveFile file(filePath(name));
    if (!file.open(QIODevice::WriteOnly)
        || file.write(QJsonDocument(entry).toJson(QJsonDocument::Compact)) < 0
        || !file.commit()) {
        qWarning() << "LocalCache::save" << name << file.errorString();
    }
}

LocalCache::Entry LocalCache::load(const QString &name)
{
    QFile file(filePath(name));
    if (!file.open(QIODevice::ReadOnly))
        return {};   // încă nu s-a salvat nimic

    // Un fișier stricat dă un obiect gol, deci o dată invalidă: ca și cum n-ar fi.
    const QJsonObject json = QJsonDocument::fromJson(file.readAll()).object();
    Entry entry;
    entry.data = json.value(kDataKey);
    entry.savedAt = QDateTime::fromString(json.value(kSavedAtKey).toString(), Qt::ISODate)
                        .toLocalTime();
    return entry;
}

void LocalCache::clear()
{
    QDir dir(folder());
    if (dir.exists() && !dir.removeRecursively())
        qWarning() << "LocalCache::clear: n-am putut șterge" << dir.path();
}
