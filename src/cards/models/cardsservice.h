#pragma once

#include <QDateTime>
#include <QObject>
#include <QUrl>
#include <QtQml/qqmlregistration.h>

#include "cardsmodel.h"

class QQmlEngine;
class QJSEngine;

// Cardurile clientului, pentru QML: CardsService.cards.
// Le cere de la server (get_cards, după tokenul contului) la pornire, dacă s-a intrat în cont,
// și la fiecare intrare; la ieșire lista se golește.
// Ultimul răspuns bun se păstrează pe telefon (LocalCache): la pornire apar imediat cardurile
// de acolo, deci codul de bare se vede și fără internet. La prima intrare, lista e goală până
// vin de la server.
// refresh(): le cere din nou (pull to refresh, portofelul la câteva secunde); lista rămâne
// cât vine răspunsul, iar refreshing e true până atunci.
// stale: ultima cerere n-a mers, deci punctele pot fi vechi, de la updatedAt.
// requestWalletLink(): linkul „Add to Google Wallet” al unui card, semnat de server
// (get_wallet_link). Vine prin walletLinkReady sau walletLinkFailed; până atunci,
// walletLinkBusy e true.
class CardsService : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    QML_SINGLETON

    Q_PROPERTY(CardsModel *cards READ cards CONSTANT)
    Q_PROPERTY(bool refreshing READ refreshing NOTIFY refreshingChanged)
    Q_PROPERTY(bool stale READ stale NOTIFY staleChanged)
    Q_PROPERTY(QDateTime updatedAt READ updatedAt NOTIFY updatedAtChanged)
    Q_PROPERTY(bool walletLinkBusy READ walletLinkBusy NOTIFY walletLinkBusyChanged)

public:
    explicit CardsService(QQmlEngine *engine, QObject *parent = nullptr);

    // Qt creează singletonul prin funcția asta: serviciul are nevoie de motor ca să găsească
    // SessionService (intrarea / ieșirea din cont).
    static CardsService *create(QQmlEngine *qmlEngine, QJSEngine *jsEngine);

    CardsModel *cards() const;
    bool refreshing() const;
    bool stale() const;
    QDateTime updatedAt() const;
    bool walletLinkBusy() const;

    Q_INVOKABLE void refresh();
    // language: „ro”, „ru” sau „en” (textele cardului din Google Wallet).
    Q_INVOKABLE void requestWalletLink(const QString &barcode, const QString &language);

signals:
    void refreshingChanged();
    void staleChanged();
    void updatedAtChanged();
    void walletLinkBusyChanged();
    void walletLinkReady(const QUrl &url);
    void walletLinkFailed(bool network); // network: n-a ajuns la server

private:
    void showSavedCards();
    void loadCards();
    void setRefreshing(bool refreshing);
    void setStale(bool stale);
    void setUpdatedAt(const QDateTime &updatedAt);
    void setWalletLinkBusy(bool busy);

    CardsModel *m_cards;
    QDateTime m_updatedAt;
    bool m_signedIn = false;
    bool m_refreshing = false;
    bool m_stale = false;
    bool m_walletLinkBusy = false;
};
