#pragma once

#include <QQuickPaintedItem>
#include <QString>
#include <QtQml/qqmlregistration.h>

#include <array>

// Codul de bare EAN-13 al unui cod de 13 cifre (sau de 12, iar cifra de control se
// calculează), cu cifrele sub bare, ca pe produse. Barele au lățime întreagă în pixeli
// fizici, deci ies clare la orice mărime.
// În QML:  AppBarcode { text: "2802930266222"; width: 280; height: 100 }
// Mereu negru pe alb (și în tema întunecată), cu marginile albe cerute de scanere.
// Dacă textul nu e un EAN-13 corect, nu desenează nimic și valid e false.
class AppBarcode : public QQuickPaintedItem
{
    Q_OBJECT
    QML_ELEMENT

    Q_PROPERTY(QString text READ text WRITE setText NOTIFY textChanged)
    Q_PROPERTY(bool valid READ isValid NOTIFY textChanged)
    Q_PROPERTY(bool showDigits READ showDigits WRITE setShowDigits NOTIFY showDigitsChanged)

public:
    explicit AppBarcode(QQuickItem *parent = nullptr);

    QString text() const;
    void setText(const QString &text);

    bool isValid() const;

    bool showDigits() const;
    void setShowDigits(bool show);

    void paint(QPainter *painter) override;

protected:
    void itemChange(ItemChange change, const ItemChangeData &value) override;

signals:
    void textChanged();
    void showDigitsChanged();

private:
    QString m_text;
    bool m_showDigits = true;
    bool m_valid = false;
    std::array<int, 13> m_digits {};   // cele 13 cifre, cu cifra de control
    std::array<bool, 95> m_modules {}; // barele: true = negru, de la stânga la dreapta
};
