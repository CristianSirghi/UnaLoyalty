pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import QtQuick.Templates as T
import UnaLoyalty

// Panoul de alegere a datei: urcă de jos, cu trei role (zi, lună, an) și „Done”.
//   AppDatePickerSheet {
//       id: sheet
//       title: qsTr("Date of birth")
//       maximumDate: new Date()            // nimic după ea (zilele, lunile de după, estompate)
//       onPicked: (value) => field.value = value
//   }
//   sheet.openWith(new Date(2000, 0, 1))  // deschis pe data dată
// Atingerea în afară, tragerea în jos de partea de sus sau „înapoi” îl închid fără alegere.
// Câmpul gata făcut, cu panoul înăuntru: AppDateField.
T.Popup {
    id: control

    property string title
    property int minimumYear: 1900
    property date maximumDate: new Date()

    // Data aleasă în role (se schimbă cât se derulează). Luna și ziua sunt ținute în ce se
    // poate alege, chiar dacă rola tocmai revine de pe o valoare estompată.
    readonly property date value: new Date(selectedYear,
                                           selectedMonth,
                                           Math.min(dayWheel.currentIndex + 1, validDays))

    signal picked(date value)

    function openWith(date) {
        const target = date > maximumDate ? maximumDate : date
        const yearIndex = Math.max(0, Math.min(years.length - 1,
                                               target.getFullYear() - minimumYear))
        yearWheel.jumpTo(yearIndex)
        monthWheel.jumpTo(target.getMonth())
        dayWheel.jumpTo(target.getDate() - 1)
        open()
    }

    readonly property var years: {
        const list = []
        for (let y = minimumYear; y <= maximumDate.getFullYear(); ++y)
            list.push(y)
        return list
    }
    readonly property var months: {
        const list = []
        for (let m = 1; m <= 12; ++m)
            list.push(Format.monthName(m))
        return list
    }
    readonly property var days: {
        const list = []
        for (let d = 1; d <= 31; ++d)
            list.push(d)
        return list
    }

    // Cât se poate alege în rola lunii și a zilei, după anul și luna alese.
    readonly property int selectedYear: years[yearWheel.currentIndex] ?? minimumYear
    readonly property bool inLastYear: selectedYear === maximumDate.getFullYear()
    readonly property int validMonths: inLastYear ? maximumDate.getMonth() + 1 : 12
    readonly property int selectedMonth: Math.min(monthWheel.currentIndex, validMonths - 1)
    readonly property int validDays: {
        const inMonth = new Date(selectedYear, selectedMonth + 1, 0).getDate()
        return inLastYear && selectedMonth === maximumDate.getMonth()
               ? Math.min(inMonth, maximumDate.getDate()) : inMonth
    }

    // 0 → 1 la urcare; tragerea în jos îl coboară cu dragOffset.
    property real slide: 0
    property real dragOffset: 0

    readonly property int itemHeight: 40

    parent: T.Overlay.overlay
    width: parent ? Math.min(parent.width, 480) : 360
    x: parent ? (parent.width - width) / 2 : 0
    y: parent ? parent.height - height * slide + dragOffset : 0
    implicitHeight: Math.max(implicitBackgroundHeight + topInset + bottomInset,
                             contentHeight + topPadding + bottomPadding)
    modal: true
    focus: true
    closePolicy: T.Popup.CloseOnEscape | T.Popup.CloseOnPressOutside
    leftPadding: Theme.spaceXl
    rightPadding: Theme.spaceXl
    topPadding: Theme.spaceS
    // Sub butoane: bara de navigare a telefonului (gesturi).
    bottomPadding: Theme.spaceXl + (parent ? parent.SafeArea.margins.bottom : 0)

    enter: Transition {
        NumberAnimation { property: "slide"; from: 0; to: 1; duration: 280; easing.type: Easing.OutCubic }
    }
    exit: Transition {
        NumberAnimation { property: "slide"; to: 0; duration: 200; easing.type: Easing.InCubic }
    }
    onClosed: dragOffset = 0

    Behavior on dragOffset {
        enabled: !dragHandler.active && control.opened
        NumberAnimation { duration: 180; easing.type: Easing.OutCubic }
    }

    T.Overlay.modal: Rectangle {
        color: Qt.rgba(0, 0, 0, 0.45)
        opacity: control.slide
    }

    background: Rectangle {
        topLeftRadius: Theme.radiusL
        topRightRadius: Theme.radiusL
        color: Theme.surface
    }

    contentItem: ColumnLayout {
        spacing: 0

        // Partea de sus (liniuța și titlul): se trage în jos ca să închidă panoul.
        ColumnLayout {
            Layout.fillWidth: true
            spacing: Theme.spaceM

            Rectangle {
                Layout.alignment: Qt.AlignHCenter
                Layout.topMargin: Theme.spaceXs
                implicitWidth: 36
                implicitHeight: 5
                radius: height / 2
                color: Theme.border
            }

            Text {
                Layout.fillWidth: true
                visible: control.title !== ""
                text: control.title
                color: Theme.textPrimary
                font.pixelSize: Theme.fontSubheading
                font.weight: Font.Bold
                horizontalAlignment: Text.AlignHCenter
                elide: Text.ElideRight
            }

            DragHandler {
                id: dragHandler
                target: null
                xAxis.enabled: false
                onActiveTranslationChanged: {
                    if (active)
                        control.dragOffset = Math.max(0, activeTranslation.y)
                }
                onActiveChanged: {
                    if (active)
                        return
                    if (control.dragOffset > 80)
                        control.close()
                    else
                        control.dragOffset = 0
                }
            }
        }

        Item {
            Layout.fillWidth: true
            Layout.topMargin: Theme.spaceM
            implicitHeight: control.itemHeight * dayWheel.visibleCount

            // Banda rândului ales, comună celor trei role.
            Rectangle {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                height: control.itemHeight
                radius: Theme.radiusS
                color: Theme.primarySubtle
            }

            RowLayout {
                anchors.fill: parent
                spacing: 0

                AppWheelPicker {
                    id: dayWheel
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.horizontalStretchFactor: 2
                    itemHeight: control.itemHeight
                    model: control.days
                    validCount: control.validDays
                    Accessible.name: qsTr("Day")
                }

                AppWheelPicker {
                    id: monthWheel
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.horizontalStretchFactor: 4
                    itemHeight: control.itemHeight
                    model: control.months
                    validCount: control.validMonths
                    Accessible.name: qsTr("Month")
                }

                AppWheelPicker {
                    id: yearWheel
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.horizontalStretchFactor: 3
                    itemHeight: control.itemHeight
                    model: control.years
                    Accessible.name: qsTr("Year")
                }
            }

            // Rândurile se pierd spre margini în fondul panoului.
            Rectangle {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                height: control.itemHeight * 1.5
                gradient: Gradient {
                    GradientStop { position: 0; color: Theme.surface }
                    GradientStop { position: 1; color: Qt.alpha(Theme.surface, 0) }
                }
            }
            Rectangle {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                height: control.itemHeight * 1.5
                gradient: Gradient {
                    GradientStop { position: 0; color: Qt.alpha(Theme.surface, 0) }
                    GradientStop { position: 1; color: Theme.surface }
                }
            }
        }

        AppButton {
            Layout.fillWidth: true
            Layout.topMargin: Theme.spaceXl
            text: qsTr("Done")
            onClicked: {
                control.picked(control.value)
                control.close()
            }
        }
    }
}
