import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import UnaLoyalty

// Codul cardului mărit pe tot ecranul, pentru casier: codul de bare mare pe alb, întors
// pe orizontală pe telefon (cifrele de sub bare, dacă scanerul nu citește, se tastează)
// și luminozitatea la maximum cât e deschis.
//   CardCodePopup { id: code }  ...  code.show(localName, barcode, brandColor)
// Se închide cu X sau cu butonul „înapoi” al telefonului.
Popup {
    id: popup

    property string localName
    property string barcode
    property color brandColor: Theme.primary

    function show(name: string, code: string, brand: color) {
        localName = name
        barcode = code
        brandColor = brand
        open()
    }

    parent: Overlay.overlay
    x: 0
    y: 0
    width: parent ? parent.width : 0
    height: parent ? parent.height : 0
    padding: 0
    modal: true
    focus: true
    closePolicy: Popup.CloseOnEscape   // Escape și butonul „înapoi” de pe Android

    // Cât e deschis: ecranul la maximum și iconițele de sus închise (fondul e alb).
    onOpened: {
        ScreenBrightness.setMaximum(true)
        SystemBars.whiteOverlay = true
    }
    onClosed: {
        ScreenBrightness.setMaximum(false)
        SystemBars.whiteOverlay = false
    }

    enter: Transition { NumberAnimation { property: "opacity"; from: 0; to: 1; duration: 150 } }
    exit: Transition { NumberAnimation { property: "opacity"; from: 1; to: 0; duration: 150 } }

    // Mereu alb (și în tema întunecată): codul se scanează pe fond deschis.
    background: Rectangle { color: Theme.cardSurface }

    contentItem: Item {
        id: codeContent

        // Pe un ecran vertical (telefonul), totul se întoarce cu 90° spre stânga: codul
        // de bare se întinde pe înălțimea ecranului, iar casierul întoarce telefonul.
        // Pe un ecran deja lat (tabletă culcată, desktop) rămâne drept.
        readonly property bool turned: height > width

        Item {
            id: turnedArea
            anchors.centerIn: parent
            width: codeContent.turned ? codeContent.height : codeContent.width
            height: codeContent.turned ? codeContent.width : codeContent.height
            rotation: codeContent.turned ? -90 : 0

            // Marginile ecranului (bara de stare, bara de navigare), văzute din conținutul
            // întors: sus-ul ecranului e acum dreapta, jos-ul e stânga.
            readonly property var safe: codeContent.SafeArea.margins

            ColumnLayout {
                id: layout
                anchors {
                    fill: parent
                    leftMargin: Theme.spaceXxl + (codeContent.turned ? turnedArea.safe.bottom : turnedArea.safe.left)
                    rightMargin: Theme.spaceXxl + (codeContent.turned ? turnedArea.safe.top : turnedArea.safe.right)
                    topMargin: Theme.spaceXxl + (codeContent.turned ? turnedArea.safe.left : turnedArea.safe.top)
                    bottomMargin: Theme.spaceXxl + (codeContent.turned ? turnedArea.safe.right : turnedArea.safe.bottom)
                }
                spacing: Theme.spaceL

                // Localul și butonul de închidere
                RowLayout {
                    id: header
                    Layout.fillWidth: true
                    spacing: Theme.spaceSPlus

                    LocalBadge {
                        localName: popup.localName
                        brandColor: popup.brandColor
                    }
                    Text {
                        Layout.fillWidth: true
                        text: popup.localName
                        color: Theme.cardText
                        font.pixelSize: Theme.fontSubheading
                        font.weight: Font.DemiBold
                        elide: Text.ElideRight
                    }
                    AppIconButton {
                        text: qsTr("Close")
                        iconPath: "M 6 6 L 18 18 M 18 6 L 6 18"
                        iconSize: 20
                        iconColor: Theme.cardText
                        color: Theme.cardSurfaceMuted
                        pressedColor: Theme.cardSurfacePressed
                        onClicked: popup.close()
                    }
                }

                Item { Layout.fillHeight: true }

                // Codul de bare cât mai mare: până la 80% din lățime (cel mult 640 px),
                // înalt cât 40% din lățime, dar fără să iasă din spațiul rămas.
                AppBarcode {
                    id: barcodeImage
                    Layout.alignment: Qt.AlignHCenter
                    readonly property real freeHeight: layout.height - header.height
                                                       - hint.height - layout.spacing * 4
                    Layout.preferredWidth: Math.max(0, Math.round(Math.min(layout.width * 0.8, 640,
                                                                           freeHeight / 0.4)))
                    Layout.preferredHeight: Math.round(Layout.preferredWidth * 0.4)
                    text: popup.barcode
                    Accessible.name: qsTr("Card barcode, enlarged")
                }

                // Doar dacă codul nu e un EAN-13 corect (nu se poate desena): codul ca text.
                Text {
                    Layout.alignment: Qt.AlignHCenter
                    visible: !barcodeImage.valid
                    text: popup.barcode
                    color: Theme.cardText
                    font.pixelSize: Theme.fontHeading
                    font.weight: Font.DemiBold
                    font.letterSpacing: 2
                }
                Text {
                    id: hint
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignHCenter
                    text: qsTr("The cashier scans the code or types it in.")
                    color: Theme.cardTextSecondary
                    font.pixelSize: Theme.fontBodySmall
                    wrapMode: Text.WordWrap
                }

                Item { Layout.fillHeight: true }
            }
        }
    }
}
