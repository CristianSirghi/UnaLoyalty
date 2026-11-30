import QtQuick
import UnaLoyalty

// Zona derulabilă (verticală) a paginilor. Toate paginile care se derulează o folosesc,
// ca derularea să se simtă la fel peste tot și să se regleze dintr-un singur loc.
//
// Viteza maximă: Qt (5 și 6, pe toate platformele) o plafonează la 2500 px/s, iar Android
// nativ permite cam 8000 dp/s; cu plafonul Qt, o aruncare rapidă cu degetul pornește mai
// „leneș” decât într-o aplicație nativă. Frânarea rămâne cea din Qt (1500, ca în Qt 5 /
// UnaWaiter). Verificat în codul Qt 6 (24.11.2026): pe Android valorile vin din tema de
// bază, fără reglaje proprii și fără scalare după densitate.
//
// Pull to refresh (ca la Android): trasă în jos de sus, pagina rămâne pe loc, iar din partea
// de sus coboară un cerc cu rotița; lăsată după prag, cere refreshRequested() și rotița se
// învârte cât refreshing e true.
//   AppFlickable {
//       pullToRefresh: true
//       refreshing: CardsService.refreshing
//       refreshTopMargin: page.SafeArea.margins.top      // sub bara de stare
//       onRefreshRequested: CardsService.refresh()
//   }
Flickable {
    id: flick

    property bool pullToRefresh: false
    property bool refreshing: false
    property real refreshTopMargin: 0

    signal refreshRequested()

    // Cât trebuie tras ca să ceară reîmprospătarea.
    readonly property real pullThreshold: 80
    readonly property real pullDistance: pullToRefresh ? Math.max(0, -verticalOvershoot) : 0
    // Rotița rămâne măcar o clipă, chiar dacă răspunsul vine imediat.
    readonly property bool spinnerShown: pullToRefresh && (refreshing || minimumSpin.running)

    // Cu pull to refresh se poate trage peste margine (verticalOvershoot), dar conținutul
    // nu se mișcă: doar cercul coboară.
    boundsBehavior: pullToRefresh ? Flickable.DragOverBounds : Flickable.StopAtBounds
    boundsMovement: Flickable.StopAtBounds
    clip: true
    maximumFlickVelocity: 8000

    onDragEnded: {
        if (pullDistance >= pullThreshold && !spinnerShown) {
            minimumSpin.restart()
            refreshRequested()
        }
    }

    Timer {
        id: minimumSpin
        interval: 600
    }

    // Cercul cu rotița. Stă în conținut (copiii unui Flickable ajung acolo), deci urmează
    // contentY ca să rămână sus pe ecran.
    Rectangle {
        id: pullIndicator

        readonly property real restY: flick.refreshTopMargin + Theme.spaceM
        // Cât s-a tras, frânat (ca un elastic), până la ceva peste prag.
        readonly property real pulledY: restY - height
                                        + Math.min(flick.pullDistance, flick.pullThreshold * 1.4) * 0.9

        visible: flick.pullToRefresh && (flick.pullDistance > 0 || flick.spinnerShown || hideAnimation.running)
        z: 100
        width: 40
        height: 40
        radius: 20
        x: (flick.width - width) / 2
        y: flick.contentY + (flick.spinnerShown ? restY : pulledY)
        color: Theme.surface
        border.width: 1
        border.color: Theme.border
        opacity: flick.spinnerShown ? 1 : Math.min(1, flick.pullDistance / flick.pullThreshold)
        scale: hideAnimation.running ? hideScale : 1

        property real hideScale: 1

        Behavior on y {
            enabled: !flick.dragging
            NumberAnimation { duration: 180; easing.type: Easing.OutCubic }
        }

        AppBusyIndicator {
            anchors.centerIn: parent
            size: 22
            running: flick.spinnerShown
            // Cât se trage, arcul se rotește după deget: arată că „se încarcă” lasă.
            rotation: flick.spinnerShown ? 0 : flick.pullDistance * 2.5
        }

        // Terminat: cercul se micșorează și dispare.
        NumberAnimation {
            id: hideAnimation
            target: pullIndicator
            property: "hideScale"
            from: 1
            to: 0
            duration: 200
            easing.type: Easing.InCubic
        }
    }

    onSpinnerShownChanged: {
        if (!spinnerShown)
            hideAnimation.restart()
    }
}
