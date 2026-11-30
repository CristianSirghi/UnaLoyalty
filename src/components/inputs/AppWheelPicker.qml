pragma ComponentBehavior: Bound
import QtQuick
import UnaLoyalty

// O rolă de alegere, ca la iOS: valorile se derulează cu degetul, cu inerție, și se opresc pe
// rândul din mijloc. Rândurile se micșorează și se estompează spre margini.
//   AppWheelPicker { model: ["Ianuarie", "Februarie", "Martie"] }
//   AppWheelPicker { model: days; validCount: 28 }   // 29–31 estompate; oprită pe ele, revine la 28
//   wheel.jumpTo(3)                                   // fără animație (la deschidere)
// Banda rândului ales și estomparea marginilor le desenează cine o folosește
// (AppDatePickerSheet): mai multe role alăturate au o singură bandă.
ListView {
    id: wheel

    property int itemHeight: 40
    property int visibleCount: 5            // impar: rândul ales e la mijloc
    // Doar primele validCount valori se pot alege; celelalte apar estompate.
    property int validCount: count
    property int horizontalAlignment: Text.AlignHCenter

    function jumpTo(index) {
        const duration = highlightMoveDuration
        highlightMoveDuration = 0
        currentIndex = index
        positionViewAtIndex(index, ListView.Center)
        highlightMoveDuration = duration
    }

    // O valoare care nu se poate alege (ex. 31 în aprilie): înapoi la ultima bună.
    function clampToValid() {
        if (validCount > 0 && currentIndex >= validCount)
            currentIndex = validCount - 1
    }

    implicitWidth: 80
    implicitHeight: itemHeight * visibleCount
    clip: true
    snapMode: ListView.SnapToItem
    highlightRangeMode: ListView.StrictlyEnforceRange
    preferredHighlightBegin: (height - itemHeight) / 2
    preferredHighlightEnd: (height + itemHeight) / 2
    highlightMoveDuration: 250
    highlightMoveVelocity: -1
    boundsBehavior: Flickable.StopAtBounds

    onMovementEnded: clampToValid()
    onValidCountChanged: clampToValid()

    Accessible.role: Accessible.List

    delegate: Text {
        id: row

        required property int index
        required property var modelData

        // Depărtarea de rândul din mijloc, în rânduri (0 = ales).
        readonly property real distance: Math.abs(y + height / 2 - wheel.contentY - wheel.height / 2)
                                         / wheel.itemHeight
        readonly property bool valid: index < wheel.validCount

        width: wheel.width
        height: wheel.itemHeight
        text: modelData
        horizontalAlignment: wheel.horizontalAlignment
        verticalAlignment: Text.AlignVCenter
        leftPadding: Theme.spaceS
        rightPadding: Theme.spaceS
        elide: Text.ElideRight
        color: valid ? Theme.textPrimary : Theme.textSecondary
        font.pixelSize: Theme.fontSubheading
        font.weight: distance < 0.5 ? Font.DemiBold : Font.Normal
        opacity: (valid ? 1 : 0.45) * Math.max(0.15, 1 - distance * 0.32)
        scale: 1 - Math.min(distance, 3) * 0.06

        // Atingerea unui rând îl aduce la mijloc.
        TapHandler {
            enabled: row.valid
            onTapped: wheel.currentIndex = row.index
        }
    }
}
