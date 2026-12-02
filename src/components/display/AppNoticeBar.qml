import QtQuick
import QtQuick.Layouts
import UnaLoyalty

// O bandă subțire cu un anunț: iconiță și text, pe toată lățimea. Apare și dispare lin, după
// `shown`; ascunsă, nu ocupă loc. Ce înseamnă anunțul decide pagina.
//   AppNoticeBar { shown: !ApiClient.online; text: qsTr("No connection"); iconPath: "M ..." }
Item {
    id: bar

    property bool shown: false
    property string text
    property string iconPath

    implicitHeight: shown ? content.implicitHeight + Theme.spaceS * 2 : 0
    visible: implicitHeight > 0
    clip: true

    Accessible.role: Accessible.AlertMessage
    Accessible.name: text

    Behavior on implicitHeight {
        NumberAnimation { duration: 300; easing.type: Easing.InOutCubic }
    }

    Rectangle {
        anchors.fill: parent
        color: Theme.noticeSurface
    }

    RowLayout {
        id: content
        anchors.centerIn: parent
        width: Math.min(implicitWidth, bar.width - Theme.spaceXl * 2)
        spacing: Theme.spaceS

        AppIcon {
            visible: bar.iconPath !== ""
            path: bar.iconPath
            size: 18
            color: Theme.noticeText
        }
        Text {
            Layout.fillWidth: true
            text: bar.text
            color: Theme.noticeText
            font.pixelSize: Theme.fontCaption
            font.weight: Font.DemiBold
            elide: Text.ElideRight
        }
    }
}
