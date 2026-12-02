#pragma once

#include <QAbstractListModel>
#include <QDateTime>
#include <QList>
#include <QString>
#include <QtQml/qqmlregistration.h>

// Un bon pe care s-a folosit cardul (get_receipts, docs/SCOP.md).
struct Receipt
{
    int serverId = 0;         // casa bonului (SERVER_ID)
    int id = 0;               // bonul pe casa lui (CHECK_ID = TMDB_COMENZ.COD); unic doar
                              // împreună cu serverId
    QString number;           // numărul afișat al bonului
    QDateTime dateTime;       // când s-a închis bonul
    double total = 0;         // suma bonului, lei (bani + puncte folosite)
    double paid = 0;          // cât s-a plătit în bani, lei (total - puncte folosite)
    double pointsEarned = 0;  // puncte primite (bonus din bon)
    double pointsSpent = 0;   // puncte folosite la plată (0 dacă nu)
};

// Bonurile unui card, cele mai noi primele, de pe server. În QML:
//   ReceiptsModel { barcode: page.selectedCard.barcode; limit: 3 }
// limit: câte bonuri arată modelul (0 = toate); count e numărul arătat.
// Rândurile au câmpurile serverId, receiptId, number, dateTime, total, paid, pointsEarned,
// pointsSpent. Cât timp așteaptă răspunsul, loading e true.
// refresh(): cere bonurile din nou fără să golească lista (pull to refresh); refreshing e
// true până vine răspunsul, loading rămâne false.
// failed: ultima cerere n-a mers. Cu lista goală înseamnă „nu știm ce bonuri sunt”, nu „nu are
// bonuri”; dacă erau deja bonuri, rămân.
class ReceiptsModel : public QAbstractListModel
{
    Q_OBJECT
    QML_ELEMENT

    Q_PROPERTY(QString barcode READ barcode WRITE setBarcode NOTIFY barcodeChanged)
    Q_PROPERTY(int limit READ limit WRITE setLimit NOTIFY limitChanged)
    Q_PROPERTY(int count READ count NOTIFY countChanged)
    Q_PROPERTY(bool loading READ loading NOTIFY loadingChanged)
    Q_PROPERTY(bool refreshing READ refreshing NOTIFY refreshingChanged)
    Q_PROPERTY(bool failed READ failed NOTIFY failedChanged)

public:
    enum Role {
        ServerIdRole = Qt::UserRole + 1,
        ReceiptIdRole,
        NumberRole,
        DateTimeRole,
        TotalRole,
        PaidRole,
        PointsEarnedRole,
        PointsSpentRole,
    };

    explicit ReceiptsModel(QObject *parent = nullptr);

    QString barcode() const;
    void setBarcode(const QString &barcode);
    int limit() const;
    void setLimit(int limit);

    int count() const;
    bool loading() const;
    bool refreshing() const;
    bool failed() const;

    Q_INVOKABLE void refresh();

    int rowCount(const QModelIndex &parent = QModelIndex()) const override;
    QVariant data(const QModelIndex &index, int role) const override;
    QHash<int, QByteArray> roleNames() const override;

signals:
    void barcodeChanged();
    void limitChanged();
    void countChanged();
    void loadingChanged();
    void refreshingChanged();
    void failedChanged();

private:
    void load();
    void request();
    void setReceipts(const QList<Receipt> &receipts);
    void setLoading(bool loading);
    void setRefreshing(bool refreshing);
    void setFailed(bool failed);

    QString m_barcode;
    int m_limit = 0;
    QList<Receipt> m_receipts;
    bool m_loading = false;
    bool m_refreshing = false;
    bool m_failed = false;
};
