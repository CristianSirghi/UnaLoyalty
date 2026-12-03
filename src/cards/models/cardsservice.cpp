#include "cardsservice.h"

#include "auth/models/sessionservice.h"
#include "core/apiclient.h"
#include "core/localcache.h"

#include <QDebug>
#include <QJsonArray>
#include <QJsonObject>
#include <QPointer>
#include <QQmlEngine>

namespace {

// Culoarea cardului când serverul nu trimite una validă (Theme.primary din tema deschisă).
const QColor kDefaultBrandColor(0x51, 0x68, 0x94);

// Numele sub care stă răspunsul get_cards în LocalCache.
const auto kCacheName = QStringLiteral("cards");

// Un card din răspunsul get_cards (docs/SCOP.md, „Serverul de test”).
Card cardFromJson(const QJsonObject &json)
{
    Card card;
    card.id = json.value(QLatin1String("ID")).toInt();
    card.localName = json.value(QLatin1String("LOCAL_NAME")).toString();
    card.points = json.value(QLatin1String("BONUS_POINTS")).toDouble();
    card.barcode = json.value(QLatin1String("BARCODE")).toString();
    card.brandColor = QColor(json.value(QLatin1String("BRAND_COLOR")).toString());
    if (!card.brandColor.isValid())
        card.brandColor = kDefaultBrandColor;
    card.bonusPercent = json.value(QLatin1String("BONUS_PRC")).toDouble();
    card.maxPayPercent = json.value(QLatin1String("MAX_BONUS_USE_PRC")).toDouble();
    card.status = json.value(QLatin1String("STATUS")).toInt(CardsModel::Active);
    card.discount = json.value(QLatin1String("DISCOUNT")).toDouble();
    return card;
}

// Lista din răspunsul get_cards, venit acum de la server sau păstrat pe telefon.
QList<Card> cardsFromJson(const QJsonArray &rows)
{
    QList<Card> cards;
    for (const QJsonValue &row : rows)
        cards.append(cardFromJson(row.toObject()));
    return cards;
}

} // namespace

CardsService::CardsService(QQmlEngine *engine, QObject *parent)
    : QObject(parent)
    , m_cards(new CardsModel(this))
{
    auto *session = engine ? engine->singletonInstance<SessionService *>("UnaLoyalty",
                                                                        "SessionService")
                           : nullptr;
    if (!session)
        return;

    // Alt cont, alte carduri: la intrare se cer din nou, la ieșire dispar.
    connect(session, &SessionService::signedInChanged, this, [this, session] {
        m_signedIn = session->signedIn();
        if (m_signedIn) {
            loadCards();
            return;
        }
        // Cele de pe telefon le șterge SessionService. Un răspuns încă pe drum e ignorat
        // (loadCards), deci rotița se oprește aici.
        m_cards->setCards({});
        setRefreshing(false);
        setStale(false);
        setUpdatedAt({});
        setWalletLinkBusy(false);
    });
    m_signedIn = session->signedIn();
    if (m_signedIn) {
        showSavedCards();
        loadCards();
    }
}

CardsService *CardsService::create(QQmlEngine *qmlEngine, QJSEngine *jsEngine)
{
    Q_UNUSED(jsEngine)
    return new CardsService(qmlEngine);
}

CardsModel *CardsService::cards() const
{
    return m_cards;
}

bool CardsService::refreshing() const
{
    return m_refreshing;
}

bool CardsService::stale() const
{
    return m_stale;
}

QDateTime CardsService::updatedAt() const
{
    return m_updatedAt;
}

bool CardsService::walletLinkBusy() const
{
    return m_walletLinkBusy;
}

void CardsService::refresh()
{
    // O cerere deja în drum aduce oricum datele proaspete.
    if (!m_signedIn || m_refreshing)
        return;
    setRefreshing(true);
    loadCards();
}

void CardsService::setRefreshing(bool refreshing)
{
    if (m_refreshing == refreshing)
        return;
    m_refreshing = refreshing;
    emit refreshingChanged();
}

void CardsService::setStale(bool stale)
{
    if (m_stale == stale)
        return;
    m_stale = stale;
    emit staleChanged();
}

void CardsService::setUpdatedAt(const QDateTime &updatedAt)
{
    if (m_updatedAt == updatedAt)
        return;
    m_updatedAt = updatedAt;
    emit updatedAtChanged();
}

void CardsService::setWalletLinkBusy(bool busy)
{
    if (m_walletLinkBusy == busy)
        return;
    m_walletLinkBusy = busy;
    emit walletLinkBusyChanged();
}

void CardsService::requestWalletLink(const QString &barcode, const QString &language)
{
    if (!m_signedIn || m_walletLinkBusy)
        return;
    setWalletLinkBusy(true);
    const QString token = ApiClient::instance()->token();
    ApiClient::instance()->command(
        QStringLiteral("get_wallet_link"),
        {{QStringLiteral("card"), barcode}, {QStringLiteral("lang"), language}},
        [self = QPointer<CardsService>(this), token](const ApiClient::Result &result) {
            // Ca la loadCards: răspunsul altui cont nu mai contează.
            if (!self || ApiClient::instance()->token() != token)
                return;
            self->setWalletLinkBusy(false);
            const QUrl url(result.data.toObject().value(QLatin1String("URL")).toString());
            // Se deschide doar pagina Google, orice ar fi venit în răspuns.
            if (!result.ok || url.scheme() != QLatin1String("https")
                || url.host() != QLatin1String("pay.google.com")) {
                qWarning() << "get_wallet_link:" << result.error;
                emit self->walletLinkFailed(!result.ok && result.network);
                return;
            }
            emit self->walletLinkReady(url);
        });
}

// La pornire: cardurile de data trecută, până răspunde serverul.
void CardsService::showSavedCards()
{
    const LocalCache::Entry saved = LocalCache::load(kCacheName);
    if (!saved.isValid())
        return;
    m_cards->setCards(cardsFromJson(saved.data.toArray()));
    setUpdatedAt(saved.savedAt);
}

void CardsService::loadCards()
{
    // Cardurile persoanelor legate de cont; contul îl află serverul din token.
    const QString token = ApiClient::instance()->token();
    ApiClient::instance()->command(
        QStringLiteral("get_cards"), {},
        [self = QPointer<CardsService>(this), token](const ApiClient::Result &result) {
            // Între timp s-a ieșit din cont (sau s-a intrat în altul): răspunsul ăsta e al
            // contului vechi și nu are ce căuta nici în listă, nici pe telefon.
            if (!self || ApiClient::instance()->token() != token)
                return;
            self->setRefreshing(false);
            // Un răspuns bun e mereu o listă (goală, dacă nu are carduri). Altceva nu
            // înlocuiește cardurile pe care le avem.
            if (!result.ok || !result.data.isArray()) {
                qWarning() << "get_cards:" << result.error;
                self->setStale(true);
                return;
            }
            self->m_cards->setCards(cardsFromJson(result.data.toArray()));
            self->setUpdatedAt(QDateTime::currentDateTime());
            self->setStale(false);
            LocalCache::save(kCacheName, result.data);
        });
}
