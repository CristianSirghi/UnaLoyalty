import QtQuick
import QtQuick.Controls
import QtQuick.Effects
import QtQuick.Layouts
import UnaLoyalty

// Un card din portofel: localul și codul de bare EAN-13 (gata de scanat la casă).
// Un card neactivat, blocat sau anulat arată în locul codului ce e cu el: omul nu-l mai încearcă
// degeaba la casă. Câmpurile vin din rândul modelului (CardsModel), după nume.
Item {
    id: card

    required property int cardId
    required property string localName
    required property real points
    required property string barcode
    required property color brandColor
    required property real bonusPercent
    required property real maxPayPercent
    required property int status       // CardsModel.Active, .Blocked...
    required property real discount

    // Ce e cu cardul, dacă nu se poate folosi; gol la un card bun. O stare pe care n-o știm nu
    // ascunde codul.
    readonly property string problem: {
        switch (status) {
        case CardsModel.NotActivated: return qsTr("Card not activated")
        case CardsModel.Blocked:      return qsTr("Card blocked")
        case CardsModel.Cancelled:    return qsTr("Card cancelled")
        }
        return ""
    }
    readonly property bool usable: problem === ""

    // Clientul vrea codul mărit (atinge codul de bare sau iconița de mărire).
    signal showCodeRequested()

    implicitWidth: 300
    implicitHeight: content.implicitHeight + Theme.spaceL + Theme.spaceLPlus

    RectangularShadow {
        anchors.fill: surface
        radius: surface.radius
        offset.y: 10
        blur: 28
        color: Theme.shadow
    }

    Rectangle {
        id: surface
        anchors.fill: parent
        radius: Theme.radiusL
        color: Theme.cardSurface
    }

    ColumnLayout {
        id: content
        anchors {
            left: parent.left
            right: parent.right
            top: parent.top
            leftMargin: Theme.spaceLPlus
            rightMargin: Theme.spaceLPlus
            topMargin: Theme.spaceL
        }
        spacing: Theme.spaceSPlus

        // Localul: inițiala în culoarea lui, numele, butonul de mărire
        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.spaceSPlus

            LocalBadge {
                localName: card.localName
                brandColor: card.brandColor
            }
            Text {
                Layout.fillWidth: true
                text: card.localName
                color: Theme.cardText
                font.pixelSize: Theme.fontSubheading
                font.weight: Font.DemiBold
                elide: Text.ElideRight
            }
            AppIconButton {
                Layout.rightMargin: -Theme.spaceSPlus
                text: qsTr("Enlarge code")
                iconPath: "M 15 3 H 21 V 9 M 9 21 H 3 V 15 M 21 3 L 14 10 M 3 21 L 10 14"
                iconSize: 20
                iconColor: Theme.cardTextSecondary
                pressedColor: Theme.cardSurfaceMuted
                // Transparent, nu ascuns: rândul își păstrează înălțimea.
                opacity: card.usable ? 1 : 0
                enabled: card.usable
                Accessible.ignored: !card.usable
                onClicked: card.showCodeRequested()
            }
        }

        // Codul sau, la un card care nu se poate folosi, ce e cu el. Locul codului rămâne la fel
        // de înalt (portofelul ia înălțimea tuturor cardurilor de la primul).
        Item {
            Layout.fillWidth: true
            implicitHeight: codeColumn.implicitHeight

            ColumnLayout {
                id: codeColumn
                width: parent.width
                spacing: Theme.spaceSPlus
                opacity: card.usable ? 1 : 0
                enabled: card.usable

                // Codul de bare EAN-13, cu cifrele sub bare: cam 70% din lățimea cardului (cel
                // mult 300 px, pe tabletă), înalt cât o treime din lățime; atingerea îl mărește.
                AbstractButton {
                    Layout.alignment: Qt.AlignHCenter
                    Layout.preferredWidth: Math.round(Math.min(content.width * 0.7, 300))
                    implicitHeight: Math.round(width * 0.36)
                    Accessible.name: qsTr("Card barcode; tap to enlarge")
                    Accessible.ignored: !card.usable
                    onClicked: card.showCodeRequested()

                    contentItem: AppBarcode {
                        id: barcodeImage
                        text: card.barcode
                    }
                    background: null
                }

                // Doar dacă codul nu e un EAN-13 corect (nu se poate desena): codul ca text.
                Text {
                    Layout.alignment: Qt.AlignHCenter
                    visible: !barcodeImage.valid
                    text: card.barcode
                    color: Theme.cardText
                    font.pixelSize: Theme.fontBody
                    font.weight: Font.Medium
                    font.letterSpacing: 1.5
                }
                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: qsTr("Tap the code to enlarge it at the till")
                    color: Theme.cardTextSecondary
                    font.pixelSize: Theme.fontSmall
                }
            }

            ColumnLayout {
                anchors.centerIn: parent
                width: parent.width
                spacing: Theme.spaceXs
                visible: !card.usable

                Text {
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignHCenter
                    text: card.problem
                    color: Theme.cardText
                    font.pixelSize: Theme.fontSubheading
                    font.weight: Font.DemiBold
                    wrapMode: Text.WordWrap
                }
                Text {
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignHCenter
                    text: qsTr("Contact the venue.")
                    color: Theme.cardTextSecondary
                    font.pixelSize: Theme.fontBodySmall
                    wrapMode: Text.WordWrap
                }
            }
        }
    }
}
