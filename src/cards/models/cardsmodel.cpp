#include "cardsmodel.h"

CardsModel::CardsModel(QObject *parent)
    : QAbstractListModel(parent)
{
}

int CardsModel::rowCount(const QModelIndex &parent) const
{
    return parent.isValid() ? 0 : int(m_cards.size());
}

QVariant CardsModel::data(const QModelIndex &index, int role) const
{
    if (!checkIndex(index, CheckIndexOption::IndexIsValid | CheckIndexOption::ParentIsInvalid))
        return {};

    const Card &card = m_cards.at(index.row());
    switch (role) {
    case CardIdRole:    return card.id;
    case LocalNameRole: return card.localName;
    case PointsRole:    return card.points;
    case BarcodeRole:   return card.barcode;
    case BrandColorRole:    return card.brandColor;
    case BonusPercentRole:  return card.bonusPercent;
    case MaxPayPercentRole: return card.maxPayPercent;
    case StatusRole:        return card.status;
    case DiscountRole:      return card.discount;
    }
    return {};
}

QHash<int, QByteArray> CardsModel::roleNames() const
{
    return {
        { CardIdRole,    "cardId" },
        { LocalNameRole, "localName" },
        { PointsRole,    "points" },
        { BarcodeRole,   "barcode" },
        { BrandColorRole,    "brandColor" },
        { BonusPercentRole,  "bonusPercent" },
        { MaxPayPercentRole, "maxPayPercent" },
        { StatusRole,        "status" },
        { DiscountRole,      "discount" },
    };
}

void CardsModel::setCards(const QList<Card> &cards)
{
    // Aceleași carduri, în aceeași ordine (o reîmprospătare): se schimbă doar valorile
    // (punctele), fără reset, ca portofelul să-și păstreze delegații, cardul ales și banda.
    bool sameCards = cards.size() == m_cards.size();
    for (qsizetype i = 0; sameCards && i < cards.size(); ++i)
        sameCards = cards.at(i).id == m_cards.at(i).id;
    if (sameCards) {
        m_cards = cards;
        if (!m_cards.isEmpty())
            emit dataChanged(index(0), index(int(m_cards.size()) - 1));
        return;
    }

    beginResetModel();
    m_cards = cards;
    endResetModel();
}
