import QtQuick
import QtQuick.Controls
import UnaLoyalty

// Buton făcut dintr-o imagine gata desenată (ex. butoanele oficiale ale altor firme, care nu
// se redesenează). Lățimea vine din proporția imaginii. `text` nu se vede: e numele citit de
// cititorul de ecran.
//   AppImageButton {
//       text: qsTr("Add to Google Wallet")
//       source: Qt.resolvedUrl("images/button.png") // resolvedUrl: calea e a paginii, nu de aici
//       imageHeight: 48
//       busy: page.waiting                          // rotiță, nu se apasă
//   }
AbstractButton {
    id: control

    property url source
    property real imageHeight: 48
    // Cât așteaptă ceva (ex. serverul): rotița în locul imaginii, apăsarea nu mai ajunge.
    property bool busy: false

    implicitWidth: image.implicitHeight > 0
                   ? imageHeight * image.implicitWidth / image.implicitHeight : 0
    implicitHeight: imageHeight

    contentItem: Item {
        Image {
            id: image
            anchors.fill: parent
            visible: !control.busy
            source: control.source
            fillMode: Image.PreserveAspectFit
            // Imaginea e mai mare decât pe ecran: fără mipmap, marginile ies zimțate.
            mipmap: true
            opacity: control.down ? 0.8 : 1.0
        }

        AppBusyIndicator {
            anchors.centerIn: parent
            visible: control.busy
            running: control.busy && control.visible
            size: 24
        }
    }

    // Cât e busy, apăsările se opresc aici (ca la AppButton).
    MouseArea {
        anchors.fill: parent
        enabled: control.busy
    }
}
