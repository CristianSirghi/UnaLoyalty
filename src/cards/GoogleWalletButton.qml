import QtQuick
import UnaLoyalty

// „Add to Google Wallet” pentru un card: cere linkul semnat de la server (CardsService) și îl
// deschide; salvarea o face Google. Dacă nu merge, spune de ce, sub buton.
//   GoogleWalletButton { barcode: page.selectedCard.barcode }
// Imaginile sunt cele oficiale și nu se schimbă (regulile Google): cel puțin 48 dp înălțime și
// 8 dp liberi în jur. Cea lată are textul pe un rând; unde nu încape, cea pe două rânduri.
Column {
    id: root

    property string barcode

    readonly property string language: ["ro", "ru"].includes(ProfileService.language)
                                       ? ProfileService.language : "en"
    // Lățimea imaginii late la înălțimea de 48 (originalele: 341, 355 și 283 pe 50).
    readonly property real wideWidth: ({ ro: 341, ru: 355, en: 283 })[language] * 48 / 50
    readonly property string imageName: width >= wideWidth ? "add-to-google-wallet-"
                                                           : "add-to-google-wallet-compact-"

    property string errorText

    spacing: Theme.spaceS

    onBarcodeChanged: errorText = ""

    Connections {
        target: CardsService
        function onWalletLinkReady(url) {
            if (!Qt.openUrlExternally(url))
                root.errorText = qsTr("Google Wallet could not be opened.")
        }
        function onWalletLinkFailed(network) {
            root.errorText = network
                    ? qsTr("No connection to the server. Check the internet and try again.")
                    : qsTr("The card could not be added to Google Wallet. Try again later.")
        }
    }

    AppImageButton {
        anchors.horizontalCenter: parent.horizontalCenter
        text: qsTr("Add to Google Wallet")
        source: Qt.resolvedUrl("images/" + root.imageName + root.language + ".png")
        busy: CardsService.walletLinkBusy
        onClicked: {
            root.errorText = ""
            CardsService.requestWalletLink(root.barcode, root.language)
        }
    }

    Text {
        width: parent.width
        visible: root.errorText !== ""
        text: root.errorText
        color: Theme.danger
        font.pixelSize: Theme.fontBodySmall
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.WordWrap
    }
}
