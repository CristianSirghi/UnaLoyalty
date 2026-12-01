import QtQuick
import QtQuick.Effects
import UnaLoyalty

// Splash-ul de la pornire (animația „Răsturnare”, aleasă 1.12.2026), peste tot ecranul.
// Pornește de pe albastrul plin cu care pornește și Android (android/res/values-v31/
// themes.xml), deci trecerea nu se vede. Apoi: cardul apare cu spatele și se întoarce cu
// fața spre client, fondul trece în degradeu, cardul din spate iese de sub el, numele
// aplicației urcă dedesubt; la final splash-ul se stinge peste prima pagină.
// Cardurile au proporțiile din iconiță (android/res/drawable/ic_launcher_foreground.xml,
// grila de 1024: cardul 440×290, banda la 58, cipul 74×56 etc.).
Item {
    id: splash

    // Animația s-a terminat și splash-ul nu se mai vede: cine l-a pus îl poate scoate.
    signal finished()

    // Cardul din față; restul se măsoară după el.
    readonly property real cardWidth: Math.min(width * 0.46, 220)
    readonly property real cardHeight: cardWidth * 290 / 440
    readonly property real cardRadius: cardHeight * 40 / 290

    // 0 → 1: cardul din spate iese de sub cel din față (cu un mic arc, de aceea poate
    // trece puțin de 1). Pozițiile se calculează din el, nu din valori fixe, ca să rămână
    // bune și dacă ecranul își schimbă mărimea în timpul animației.
    property real behindProgress: 0

    // Atingerile nu trec la paginile de dedesubt cât se vede splash-ul.
    MouseArea { anchors.fill: parent }

    Rectangle {
        anchors.fill: parent
        color: Theme.splashBackground
    }

    // Degradeul apare peste albastrul plin, cât se răstoarnă cardul.
    Rectangle {
        id: gradientLayer
        anchors.fill: parent
        opacity: 0
        gradient: Gradient {
            GradientStop { position: 0; color: Theme.splashGradientTop }
            GradientStop { position: 0.55; color: Theme.splashBackground }
            GradientStop { position: 1; color: Theme.splashGradientBottom }
        }
    }

    // Cardurile și numele; la ieșire cresc puțin, cât se stinge splash-ul.
    Item {
        id: content
        anchors.fill: parent

        // Cardul din față. Grupul (cu cel din spate, care iese sus-stânga) are mijlocul la
        // 0,405 din lățime și 0,276 din înălțimea cardului: îl punem pe mijlocul
        // orizontal, puțin deasupra mijlocului vertical, ca să încapă numele dedesubt.
        Item {
            id: cards
            width: splash.cardWidth
            height: splash.cardHeight
            x: splash.width / 2 - width * 0.405
            y: splash.height * 0.44 - height * 0.276

            // Cardul din spate: alb transparent, înclinat cu 10°, ca în iconiță.
            Rectangle {
                width: parent.width
                height: parent.height
                radius: splash.cardRadius
                color: Theme.splashCardBehind
                x: -parent.width * 84 / 440 * splash.behindProgress
                y: -parent.height * 130 / 290 * splash.behindProgress
                rotation: -10 * splash.behindProgress
                opacity: Math.min(1, splash.behindProgress)
            }

            Flipable {
                id: flip
                anchors.fill: parent
                opacity: 0
                scale: 0.7

                // 180 = se vede spatele cardului, 0 = fața
                property real angle: 180

                transform: Rotation {
                    origin.x: flip.width / 2
                    origin.y: flip.height / 2
                    axis { x: 0; y: 1; z: 0 }
                    angle: flip.angle
                }

                front: Item {
                    anchors.fill: parent

                    RectangularShadow {
                        anchors.fill: frontFace
                        radius: frontFace.radius
                        offset.y: splash.cardHeight * 0.06
                        blur: 24
                        color: Theme.splashShadow
                    }

                    Rectangle {
                        id: frontFace
                        anchors.fill: parent
                        radius: splash.cardRadius
                        gradient: Gradient {
                            GradientStop { position: 0; color: Theme.splashCardTop }
                            GradientStop { position: 1; color: Theme.splashCardBottom }
                        }

                        // Banda magnetică
                        Rectangle {
                            width: parent.width
                            y: parent.height * 58 / 290
                            height: parent.height * 58 / 290
                            color: Theme.splashCardStripe
                        }

                        // Cipul
                        Rectangle {
                            x: parent.width * 48 / 440
                            y: parent.height * 162 / 290
                            width: parent.width * 74 / 440
                            height: parent.height * 56 / 290
                            radius: height * 12 / 56
                            gradient: Gradient {
                                GradientStop { position: 0; color: Theme.splashChipLight }
                                GradientStop { position: 1; color: Theme.splashChipDark }
                            }
                        }

                        // Rândul de text de pe card
                        Rectangle {
                            x: parent.width * 266 / 440
                            y: parent.height * 230 / 290
                            width: parent.width * 128 / 440
                            height: parent.height * 22 / 290
                            radius: height / 2
                            color: Theme.splashCardLine
                        }
                    }
                }

                back: Item {
                    anchors.fill: parent

                    RectangularShadow {
                        anchors.fill: rearFace
                        radius: rearFace.radius
                        offset.y: splash.cardHeight * 0.06
                        blur: 24
                        color: Theme.splashShadow
                    }

                    Rectangle {
                        id: rearFace
                        anchors.fill: parent
                        radius: splash.cardRadius
                        gradient: Gradient {
                            GradientStop { position: 0; color: Theme.splashCardRearTop }
                            GradientStop { position: 1; color: Theme.splashCardRearBottom }
                        }

                        Rectangle {
                            width: parent.width
                            y: parent.height * 0.16
                            height: parent.height * 0.22
                            color: Theme.splashCardRearStripe
                        }
                    }
                }
            }
        }

        Text {
            id: title
            anchors.horizontalCenter: parent.horizontalCenter
            y: cards.y + cards.height + Theme.spaceXxl * 2
            text: Qt.application.name
            color: Theme.splashText
            font.pixelSize: Theme.fontTitle
            font.weight: Font.Bold
            opacity: 0
            transform: Translate { id: titleShift; y: 12 }
        }
    }

    SequentialAnimation {
        running: true

        ParallelAnimation {
            // Cardul apare (cu spatele) și se răstoarnă: întâi trece puțin de față
            // (-12°, mărit 1,05), apoi se așază.
            NumberAnimation { target: flip; property: "opacity"; to: 1; duration: 200 }
            SequentialAnimation {
                PauseAnimation { duration: 100 }
                ParallelAnimation {
                    NumberAnimation { target: flip; property: "angle"; to: -12; duration: 600; easing.type: Easing.InOutCubic }
                    NumberAnimation { target: flip; property: "scale"; to: 1.05; duration: 600; easing.type: Easing.InOutCubic }
                }
                ParallelAnimation {
                    NumberAnimation { target: flip; property: "angle"; to: 0; duration: 400; easing.type: Easing.OutCubic }
                    NumberAnimation { target: flip; property: "scale"; to: 1; duration: 400; easing.type: Easing.OutCubic }
                }
            }

            // Fondul: din albastru plin în degradeu
            SequentialAnimation {
                PauseAnimation { duration: 150 }
                NumberAnimation { target: gradientLayer; property: "opacity"; to: 1; duration: 1000; easing.type: Easing.InOutQuad }
            }

            // Cardul din spate iese de sub cel din față
            SequentialAnimation {
                PauseAnimation { duration: 1000 }
                NumberAnimation { target: splash; property: "behindProgress"; to: 1; duration: 600; easing.type: Easing.OutBack }
            }

            // Numele urcă și apare
            SequentialAnimation {
                PauseAnimation { duration: 1250 }
                ParallelAnimation {
                    NumberAnimation { target: title; property: "opacity"; to: 1; duration: 450; easing.type: Easing.OutCubic }
                    NumberAnimation { target: titleShift; property: "y"; to: 0; duration: 450; easing.type: Easing.OutCubic }
                }
            }
        }

        PauseAnimation { duration: 350 }

        // Splash-ul se stinge peste prima pagină
        ParallelAnimation {
            NumberAnimation { target: splash; property: "opacity"; to: 0; duration: 300; easing.type: Easing.InOutQuad }
            NumberAnimation { target: content; property: "scale"; to: 1.06; duration: 300; easing.type: Easing.InQuad }
        }

        ScriptAction { script: splash.finished() }
    }
}
