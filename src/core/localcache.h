#pragma once

#include <QDateTime>
#include <QJsonValue>
#include <QString>

// Ultimele răspunsuri bune ale serverului, păstrate pe telefon, ca aplicația să arate ceva și
// fără internet. Nu știe ce e în ele: ține un JSON sub un nume.
//   LocalCache::save("cards", data);
//   const LocalCache::Entry entry = LocalCache::load("cards");   // entry.savedAt, entry.data
//
// Sunt datele contului, deci SessionService le șterge pe toate (clear) când se iese din cont.
// Stau în fișiere, în zona privată a aplicației; nu în folderul de cache al sistemului, pe care
// Android îl poate goli singur. Setările mici (limba, tema, tokenul) rămân în QSettings.
namespace LocalCache {

struct Entry
{
    QJsonValue data;
    QDateTime savedAt;   // ora locală; invalidă dacă nu e nimic salvat

    bool isValid() const { return savedAt.isValid(); }
};

// Numele devine numele fișierului: doar litere mici, fără spații (ex. "cards").
void save(const QString &name, const QJsonValue &data);
Entry load(const QString &name);
void clear();

} // namespace LocalCache
