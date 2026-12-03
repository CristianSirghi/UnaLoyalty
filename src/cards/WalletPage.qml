pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import UnaLoyalty

// Ecranul principal, „Cardurile mele”: portofelul.
//  - sus, o bandă în culoarea localului cu cardurile, derulabile stânga/dreapta;
//    fiecare card are codul de bare gata de scanat (zero atingeri până la cod);
//    ultimul din șir e „+ Adaugă un card”;
//  - sub bandă, plăcile cu punctele și regulile cardului ales;
//  - pe Android, sub plăci, „Add to Google Wallet”;
//  - apoi ultimele bonuri ale cardului ales (sau un desen, dacă nu are).
// Datele vin din C++ (CardsService, ReceiptsModel); aici doar se afișează.
// Reîmprospătarea (punctele după o plată): trasă în jos (pull to refresh), la fiecare 30 s cât
// portofelul e pe ecran și de fiecare dată când revine pe ecran (din alt tab, din alt ecran,
// la întoarcerea în aplicație). În Back, punctele ajung la cel mult un minut după bon
// (job-ul pkg_cards.sync_sales).
Page {
    id: page
    title: qsTr("My cards")

    background: Rectangle { color: Theme.background }

    // Cardurile: câte unul, centrat, pe toată lățimea fără margini (cel mult 420 px, pe
    // tabletă). Vecinii nu se văd (Kristian, 30.11.2026): că se pot derula o spun punctele
    // de pagină. Între carduri e cel puțin o margine, ca nici umbra vecinului să nu intre.
    readonly property real cardWidth: Math.min(width - Theme.spaceXl * 2, 420)
    readonly property real cardSideMargin: (width - cardWidth) / 2
    readonly property real cardGap: cardSideMargin + Theme.spaceS
    readonly property real cardStep: cardWidth + cardGap
    readonly property real cardHeight: cardRepeater.count > 0 && cardRepeater.itemAt(0)
                                       ? cardRepeater.itemAt(0).implicitHeight : 320

    // Poziția în șir: 0..count-1 = un card, count = „+ Adaugă un card”.
    property int currentIndex: 0
    readonly property int slotCount: cardRepeater.count + 1
    readonly property bool onAddSlide: currentIndex >= cardRepeater.count

    // Cardul ales (null pe „+ Adaugă un card” sau când nu e niciun card).
    readonly property WalletCard selectedCard: onAddSlide ? null
                                               : cardRepeater.itemAt(currentIndex) as WalletCard
    readonly property color accent: selectedCard ? selectedCard.brandColor : Theme.primary

    // Codul mărit pe tot ecranul (atingerea codului de pe card).
    CardCodePopup {
        id: codePopup
    }

    // Istoricul complet al cardului ales („Toate”); câmpurile i se dau la deschidere (push).
    Component {
        id: receiptsHistory
        ReceiptsHistoryPage {}
    }

    // Ultimele bonuri ale cardului ales; modelul C++ le încarcă singur de pe server, după
    // codul cardului. (id-ul nu e „receipts”: ReceiptList are o proprietate cu numele ăsta.)
    ReceiptsModel {
        id: recentReceipts
        barcode: page.selectedCard ? page.selectedCard.barcode : ""
        limit: 3
    }

    function refreshAll() {
        CardsService.refresh()
        recentReceipts.refresh()
    }

    // Portofelul e chiar acum pe ecran, cu aplicația deschisă.
    readonly property bool live: visible && Application.state === Qt.ApplicationActive
                                 && SessionService.signedIn
    onLiveChanged: {
        if (live)
            refreshAll()
    }

    // A revenit conexiunea: datele noi imediat, nu la următoarele 30 s.
    Connections {
        target: ApiClient
        function onOnlineChanged() {
            if (ApiClient.online && page.live)
                page.refreshAll()
        }
    }

    Timer {
        interval: 30000
        repeat: true
        running: page.live
        onTriggered: page.refreshAll()
    }

    AppFlickable {
        id: scroller
        anchors.fill: parent
        contentHeight: content.implicitHeight + Theme.spaceXxl
        pullToRefresh: true
        refreshing: CardsService.refreshing || recentReceipts.refreshing
        refreshTopMargin: page.SafeArea.margins.top
        onRefreshRequested: page.refreshAll()

        ColumnLayout {
            id: content
            width: scroller.width
            spacing: 0

            // ---- Banda colorată, cu titlul, cardurile și punctele de pagină ----
            Rectangle {
                id: band
                Layout.fillWidth: true
                // Pe telefon banda urcă sub bara de stare; conținutul ei începe sub ea.
                readonly property real topInset: page.SafeArea.margins.top
                implicitHeight: bandContent.implicitHeight + topInset + Theme.spaceXxl + 64
                color: page.accent
                topLeftRadius: 0
                topRightRadius: 0
                bottomLeftRadius: 28
                bottomRightRadius: 28

                Behavior on color { ColorAnimation { duration: 250 } }

                ColumnLayout {
                    id: bandContent
                    anchors {
                        left: parent.left
                        right: parent.right
                        top: parent.top
                        topMargin: band.topInset + Theme.spaceXxl
                    }
                    spacing: Theme.spaceMPlus

                    RowLayout {
                        Layout.fillWidth: true
                        Layout.leftMargin: Theme.spaceXl
                        Layout.rightMargin: Theme.spaceXl

                        Text {
                            Layout.fillWidth: true
                            text: page.title
                            color: Theme.textOnPrimary
                            font.pixelSize: Theme.fontHeadingLarge
                            font.weight: Font.Bold
                        }
                        Text {
                            text: page.onAddSlide
                                  ? qsTr("new card")
                                  : qsTr("%1 of %2").arg(page.currentIndex + 1).arg(cardRepeater.count)
                            color: Theme.textOnPrimaryMuted
                            font.pixelSize: Theme.fontCaption
                            font.weight: Font.Medium
                        }
                    }

                    // Cardurile, derulabile stânga/dreapta, câte unul pe rând
                    Flickable {
                        id: carousel
                        Layout.fillWidth: true
                        Layout.preferredHeight: page.cardHeight + 12   // loc pentru umbră
                        contentWidth: cardsRow.width + page.cardSideMargin * 2
                        contentHeight: height
                        flickableDirection: Flickable.HorizontalFlick
                        boundsBehavior: Flickable.StopAtBounds

                        // Se oprește mereu exact pe un card: o tragere scurtă duce la
                        // vecinul din direcția ei, una lentă la cel mai apropiat.
                        function snapTo(index) {
                            const i = Math.max(0, Math.min(index, page.slotCount - 1))
                            page.currentIndex = i
                            snapAnimation.to = Math.min(i * page.cardStep,
                                                        Math.max(0, contentWidth - width))
                            snapAnimation.restart()
                        }

                        // Altă lățime (rotirea telefonului): rămâne pe același card.
                        onWidthChanged: snapTo(page.currentIndex)

                        onFlickStarted: {
                            const direction = horizontalVelocity > 0 ? 1 : -1
                            cancelFlick()
                            snapTo(page.currentIndex + direction)
                        }
                        onMovementEnded: {
                            if (!snapAnimation.running)
                                snapTo(Math.round(contentX / page.cardStep))
                        }

                        NumberAnimation {
                            id: snapAnimation
                            target: carousel
                            property: "contentX"
                            duration: 250
                            easing.type: Easing.OutCubic
                        }

                        Row {
                            id: cardsRow
                            x: page.cardSideMargin
                            spacing: page.cardGap

                            Repeater {
                                id: cardRepeater
                                model: CardsService.cards

                                // Lista s-a schimbat (ex. a venit de la server mai scurtă):
                                // poziția rămâne în șir.
                                onCountChanged: carousel.snapTo(page.currentIndex)

                                delegate: WalletCard {
                                    id: walletCard
                                    width: page.cardWidth
                                    onShowCodeRequested: codePopup.show(walletCard.localName,
                                                                        walletCard.barcode,
                                                                        walletCard.brandColor)
                                }
                            }

                            AddCardSlide {
                                width: page.cardWidth
                                height: page.cardHeight
                            }
                        }
                    }

                    // Punctele de pagină: unde ești în șir
                    Row {
                        Layout.alignment: Qt.AlignHCenter
                        spacing: Theme.spaceXsPlus

                        Repeater {
                            model: page.slotCount
                            delegate: Rectangle {
                                required property int index
                                width: index === page.currentIndex ? 18 : 6
                                height: 6
                                radius: 3
                                color: index === page.currentIndex
                                       ? Theme.textOnPrimary : Theme.bandIndicator
                                Behavior on width { NumberAnimation { duration: 150 } }
                            }
                        }
                    }
                }
            }

            // ---- Plăcile cu puncte, urcate pe jumătate peste bandă ----
            Item {
                Layout.fillWidth: true
                Layout.preferredHeight: tiles.implicitHeight - 44
                visible: page.selectedCard !== null
                z: 1

                RowLayout {
                    id: tiles
                    x: Theme.spaceXl
                    y: -44
                    width: parent.width - Theme.spaceXl * 2
                    spacing: Theme.spaceM

                    WalletStatTile {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        Layout.preferredWidth: 1
                        label: qsTr("Available points")
                        value: page.selectedCard ? Format.points(page.selectedCard.points) : ""
                        // Fără internet, punctele sunt cele păstrate pe telefon: de când sunt.
                        note: CardsService.stale
                              ? qsTr("Updated %1").arg(Format.shortDateTime(CardsService.updatedAt))
                              : ""
                    }
                    WalletStatTile {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        Layout.preferredWidth: 1
                        // Ce dă cardul: puncte, reducere pe loc sau amândouă (reducerea, în notă).
                        readonly property real bonus: page.selectedCard ? page.selectedCard.bonusPercent : 0
                        readonly property real discount: page.selectedCard ? page.selectedCard.discount : 0
                        readonly property real maxPay: page.selectedCard ? page.selectedCard.maxPayPercent : 0
                        readonly property bool discountOnly: bonus <= 0 && discount > 0
                        label: discountOnly ? qsTr("Discount on every receipt")
                                            : qsTr("Bonus on every receipt")
                        value: discountOnly ? Format.percent(discount)
                                            : bonus > 0 ? Format.percent(bonus) : "—"
                        valueColor: page.accent
                        note: {
                            const lines = []
                            if (bonus > 0 && maxPay > 0)
                                lines.push(qsTr("Pay with points up to %1 of the receipt")
                                               .arg(Format.percent(maxPay)))
                            if (bonus > 0 && discount > 0)
                                lines.push(qsTr("Plus %1 discount on every receipt")
                                               .arg(Format.percent(discount)))
                            return lines.join("\n")
                        }
                    }
                }
            }

            // ---- Google Wallet: doar pe Android și doar un card activ (altul e refuzat) ----
            GoogleWalletButton {
                Layout.fillWidth: true
                Layout.leftMargin: Theme.spaceXl
                Layout.rightMargin: Theme.spaceXl
                Layout.topMargin: Theme.spaceL
                visible: Qt.platform.os === "android" && page.selectedCard !== null
                         && page.selectedCard.status === CardsModel.Active
                barcode: page.selectedCard ? page.selectedCard.barcode : ""
            }

            // ---- Ultimele bonuri ----
            RowLayout {
                Layout.fillWidth: true
                Layout.leftMargin: Theme.spaceXl
                Layout.rightMargin: Theme.spaceXl
                Layout.topMargin: Theme.spaceXxl
                Layout.bottomMargin: Theme.spaceSPlus
                Layout.preferredHeight: 36
                visible: page.selectedCard !== null

                Text {
                    Layout.fillWidth: true
                    text: qsTr("Recent receipts")
                    color: Theme.textPrimary
                    font.pixelSize: Theme.fontSubheading
                    font.weight: Font.DemiBold
                }
                AppButton {
                    visible: recentReceipts.count > 0
                    implicitHeight: 36
                    leftPadding: Theme.spaceL
                    rightPadding: Theme.spaceL
                    variant: "secondary"
                    text: qsTr("All")
                    onClicked: page.StackView.view.push(receiptsHistory, {
                        barcode: page.selectedCard.barcode,
                        localName: page.selectedCard.localName,
                        accent: page.accent
                    })
                }
            }

            ReceiptList {
                Layout.fillWidth: true
                Layout.leftMargin: Theme.spaceXl
                Layout.rightMargin: Theme.spaceXl
                visible: page.selectedCard !== null && recentReceipts.count > 0
                receipts: recentReceipts
                localName: page.selectedCard ? page.selectedCard.localName : ""
                accent: page.accent
                stackView: page.StackView.view
            }

            ReceiptsEmptyState {
                Layout.fillWidth: true
                Layout.leftMargin: Theme.spaceXxl + Theme.spaceL
                Layout.rightMargin: Theme.spaceXxl + Theme.spaceL
                Layout.topMargin: Theme.spaceS
                // Nu cât încă se încarcă: altfel ar apărea o clipă „fără bonuri”.
                visible: page.selectedCard !== null && recentReceipts.count === 0
                         && !recentReceipts.loading
                accent: page.accent
                failed: recentReceipts.failed
            }

            // ---- Pe „+ Adaugă un card”: o explicație în loc de puncte și bonuri ----
            ColumnLayout {
                Layout.fillWidth: true
                Layout.leftMargin: Theme.spaceXxl + Theme.spaceXs
                Layout.rightMargin: Theme.spaceXxl + Theme.spaceXs
                Layout.topMargin: Theme.spaceXl
                spacing: Theme.spaceXsPlus
                visible: page.onAddSlide

                Text {
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignHCenter
                    text: qsTr("Have a card from another venue?")
                    color: Theme.textPrimary
                    font.pixelSize: Theme.fontBodyLarge
                    font.weight: Font.DemiBold
                    wrapMode: Text.WordWrap
                }
                Text {
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignHCenter
                    text: qsTr("Add it here and keep them all in one place.")
                    color: Theme.textSecondary
                    font.pixelSize: Theme.fontBodySmall
                    wrapMode: Text.WordWrap
                }
            }
        }
    }

    // Pe telefon: la derulare, cardurile și bonurile trec pe sub fâșia asta (în culoarea
    // benzii), nu pe sub ora din bara de stare; iconițele albe rămân lizibile.
    AppStatusBarScrim {
        color: page.accent
    }
}
