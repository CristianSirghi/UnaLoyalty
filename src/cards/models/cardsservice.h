#pragma once

#include <QObject>
#include <QtQml/qqmlregistration.h>

#include "cardsmodel.h"

class QQmlEngine;
class QJSEngine;

// Cardurile clientului, pentru QML: CardsService.cards.
// Le cere de la server (get_cards, după tokenul contului) la pornire, dacă s-a intrat în cont,
// și la fiecare intrare; la ieșire lista se golește. Până vin, lista e goală.
// refresh(): le cere din nou (pull to refresh, portofelul la câteva secunde); lista rămâne
// cât vine răspunsul, iar refreshing e true până atunci.
class CardsService : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    QML_SINGLETON

    Q_PROPERTY(CardsModel *cards READ cards CONSTANT)
    Q_PROPERTY(bool refreshing READ refreshing NOTIFY refreshingChanged)

public:
    explicit CardsService(QQmlEngine *engine, QObject *parent = nullptr);

    // Qt creează singletonul prin funcția asta: serviciul are nevoie de motor ca să găsească
    // SessionService (intrarea / ieșirea din cont).
    static CardsService *create(QQmlEngine *qmlEngine, QJSEngine *jsEngine);

    CardsModel *cards() const;
    bool refreshing() const;

    Q_INVOKABLE void refresh();

signals:
    void refreshingChanged();

private:
    void loadCards();
    void setRefreshing(bool refreshing);

    CardsModel *m_cards;
    bool m_signedIn = false;
    bool m_refreshing = false;
};
