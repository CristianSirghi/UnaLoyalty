import QtQuick
import QtQuick.Controls
import UnaLoyalty

// Căsuța de bifat, cu textul lângă ea (pe câte rânduri e nevoie). Atingerea textului bifează;
// atingerea unui link din text nu bifează, ci dă linkActivated(link), iar pagina decide ce deschide.
//   AppCheckBox { text: qsTr("Remember me"); checked: true }
//   AppCheckBox {
//       text: qsTr("I have read the <a href=\"terms\">Terms</a>.")
//       onLinkActivated: link => Qt.openUrlExternally(page.termsUrl)
//   }
AbstractButton {
    id: control

    signal linkActivated(string link)

    readonly property int boxSize: 22

    checkable: true

    implicitWidth: implicitContentWidth + leftPadding + rightPadding
    implicitHeight: Math.max(implicitContentHeight + topPadding + bottomPadding,
                             Theme.touchTarget)

    topPadding: Theme.spaceSPlus
    bottomPadding: Theme.spaceSPlus
    leftPadding: boxSize + Theme.spaceM

    font.pixelSize: Theme.fontBodySmall

    opacity: enabled ? 1.0 : 0.5

    Accessible.role: Accessible.CheckBox
    Accessible.checkable: true
    Accessible.checked: control.checked
    Accessible.name: control.text.replace(/<[^>]*>/g, "")   // fără marcajul linkului

    // Căsuța stă lângă primul rând de text.
    indicator: Rectangle {
        y: control.topPadding
        width: control.boxSize
        height: control.boxSize
        radius: 6
        color: control.checked ? (control.down ? Theme.primaryPressed : Theme.primary)
                               : (control.down ? Theme.surfaceMuted : Theme.surface)
        border.width: control.checked ? 0 : 2
        border.color: Theme.textSecondary

        AppIcon {
            anchors.centerIn: parent
            visible: control.checked
            size: 18
            color: Theme.textOnPrimary
            path: "M 5 12 L 10 17 L 19 7"
        }
    }

    contentItem: Text {
        // Primul rând la mijlocul căsuței
        topPadding: Theme.spaceXxs
        text: control.text
        textFormat: Text.StyledText
        font: control.font
        color: Theme.textPrimary
        linkColor: Theme.primary
        wrapMode: Text.WordWrap
        onLinkActivated: link => control.linkActivated(link)
    }

    background: null
}
