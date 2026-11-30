#include "appbarcode.h"

#include <QFont>
#include <QPainter>
#include <QQuickWindow>

#include <cmath>

namespace {

// Lățimea codului, în module (cea mai subțire bară). Codul are 95 de module; în stânga
// stau 11 module albe (acolo e și prima cifră), în dreapta 7: zonele liniștite din
// standardul EAN-13 (GS1).
constexpr int CodeModules = 95;
constexpr int LeftQuiet = 11;
constexpr int RightQuiet = 7;
constexpr int TotalModules = LeftQuiet + CodeModules + RightQuiet;

// Codarea „L” a cifrelor 0–9 (7 module, bitul cel mai semnificativ e primul modul).
// Din ea ies celelalte două: „R” = L inversat (alb ↔ negru), „G” = R citit invers.
constexpr std::array<int, 10> LCodes = {
    0b0001101, 0b0011001, 0b0010011, 0b0111101, 0b0100011,
    0b0110001, 0b0101111, 0b0111011, 0b0110111, 0b0001011,
};

// Prima cifră nu are bare proprii: alege, pentru cifrele 2–7, codarea L sau G.
// Bitul 5 e cifra 2, bitul 0 e cifra 7; 1 = G.
constexpr std::array<int, 10> FirstDigitParity = {
    0b000000, 0b001011, 0b001101, 0b001110, 0b010011,
    0b011001, 0b011100, 0b010101, 0b010110, 0b011010,
};

int rCode(int digit)
{
    return ~LCodes[size_t(digit)] & 0x7F;
}

int gCode(int digit)
{
    const int r = rCode(digit);
    int g = 0;
    for (int i = 0; i < 7; ++i)
        if (r & (1 << i))
            g |= 1 << (6 - i);
    return g;
}

// Cifra de control EAN-13 pentru primele 12 cifre: pozițiile pare (a 2-a, a 4-a…)
// cântăresc 3, celelalte 1.
int checkDigit(const std::array<int, 13> &digits)
{
    int sum = 0;
    for (int i = 0; i < 12; ++i)
        sum += digits[size_t(i)] * (i % 2 == 0 ? 1 : 3);
    return (10 - sum % 10) % 10;
}

} // namespace

AppBarcode::AppBarcode(QQuickItem *parent)
    : QQuickPaintedItem(parent)
{
    // Barele trebuie să aibă margini tăiate drept, nu netezite.
    setAntialiasing(false);
    // Desenul acoperă tot (fond alb): Qt nu mai amestecă cu ce e dedesubt.
    setOpaquePainting(true);
    setImplicitWidth(TotalModules * 2);
    setImplicitHeight(100);
}

void AppBarcode::itemChange(ItemChange change, const ItemChangeData &value)
{
    // Pe un ecran cu altă densitate de pixeli, barele se recalculează.
    if (change == ItemDevicePixelRatioHasChanged)
        update();
    QQuickPaintedItem::itemChange(change, value);
}

QString AppBarcode::text() const
{
    return m_text;
}

bool AppBarcode::isValid() const
{
    return m_valid;
}

void AppBarcode::setText(const QString &text)
{
    if (m_text == text)
        return;
    m_text = text;

    m_valid = false;
    m_modules.fill(false);

    const QString code = m_text.trimmed();
    bool digitsOnly = !code.isEmpty();
    for (const QChar c : code)
        digitsOnly = digitsOnly && c >= u'0' && c <= u'9';

    if (digitsOnly && (code.size() == 12 || code.size() == 13)) {
        for (int i = 0; i < 12; ++i)
            m_digits[size_t(i)] = code.at(i).digitValue();
        const int check = checkDigit(m_digits);
        // Cu 13 cifre, ultima trebuie să fie cifra de control corectă: altfel scanerul
        // ar refuza codul și e mai bine să nu-l arătăm.
        if (code.size() == 12 || code.at(12).digitValue() == check) {
            m_digits[12] = check;
            m_valid = true;
        }
    }

    if (m_valid) {
        int pos = 0;
        auto put = [&](int pattern, int length) {
            for (int i = length - 1; i >= 0; --i)
                m_modules[size_t(pos++)] = pattern & (1 << i);
        };
        put(0b101, 3);                                   // începutul
        const int parity = FirstDigitParity[size_t(m_digits[0])];
        for (int i = 1; i <= 6; ++i) {
            const bool g = parity & (1 << (6 - i));
            put(g ? gCode(m_digits[size_t(i)]) : LCodes[size_t(m_digits[size_t(i)])], 7);
        }
        put(0b01010, 5);                                 // mijlocul
        for (int i = 7; i <= 12; ++i)
            put(rCode(m_digits[size_t(i)]), 7);
        put(0b101, 3);                                   // sfârșitul
    }

    emit textChanged();
    update();
}

bool AppBarcode::showDigits() const
{
    return m_showDigits;
}

void AppBarcode::setShowDigits(bool show)
{
    if (m_showDigits == show)
        return;
    m_showDigits = show;
    emit showDigitsChanged();
    update();
}

void AppBarcode::paint(QPainter *painter)
{
    painter->fillRect(boundingRect(), Qt::white);
    if (!m_valid)
        return;

    // Modul de lățime întreagă (în pixeli fizici), ca toate barele să fie egale și
    // clare; codul se centrează în spațiul rămas.
    const qreal dpr = window() ? window()->effectiveDevicePixelRatio() : 1.0;
    const qreal module = qMax(1.0, std::floor(width() * dpr / TotalModules)) / dpr;
    const qreal codeLeft = std::round((width() - module * TotalModules) / 2 * dpr) / dpr
                           + LeftQuiet * module;

    // Cifrele: cam cât 8 module de înalte; barele de ghidaj (început, mijloc, sfârșit)
    // coboară până la jumătatea lor, ca pe produse.
    QFont font = painter->font();
    font.setPixelSize(qMax(8, int(std::round(module * 8))));
    const qreal digitsHeight = m_showDigits ? std::round(font.pixelSize() * 1.15) : 0;
    const qreal barsBottom = std::round((height() - digitsHeight) * dpr) / dpr;
    const qreal guardBottom = m_showDigits
        ? std::round((barsBottom + digitsHeight / 2) * dpr) / dpr
        : barsBottom;

    auto isGuard = [](int i) {
        return i < 3 || (i >= 45 && i < 50) || i >= 92;
    };

    painter->setPen(Qt::NoPen);
    painter->setBrush(Qt::black);
    for (int i = 0; i < CodeModules; ++i) {
        if (!m_modules[size_t(i)])
            continue;
        const qreal bottom = isGuard(i) ? guardBottom : barsBottom;
        painter->drawRect(QRectF(codeLeft + i * module, 0, module, bottom));
    }

    if (!m_showDigits)
        return;

    painter->setFont(font);
    painter->setPen(Qt::black);
    const QRectF digitsRow(0, barsBottom, 0, height() - barsBottom);
    auto drawDigit = [&](int digit, qreal left, qreal w) {
        painter->drawText(QRectF(left, digitsRow.top(), w, digitsRow.height()),
                          Qt::AlignHCenter | Qt::AlignVCenter, QString::number(digit));
    };
    // Prima cifră stă în zona albă din stânga, lângă barele de început.
    drawDigit(m_digits[0], codeLeft - 9 * module, 7 * module);
    // Fiecare cifră de după stă sub cele 7 module ale ei.
    for (int i = 1; i <= 6; ++i)
        drawDigit(m_digits[size_t(i)], codeLeft + (3 + (i - 1) * 7) * module, 7 * module);
    for (int i = 7; i <= 12; ++i)
        drawDigit(m_digits[size_t(i)], codeLeft + (50 + (i - 7) * 7) * module, 7 * module);
}
