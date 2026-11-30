import QtQuick
import QtQuick.Layouts
import QtQuick.Templates as T
import UnaLoyalty

// Câmpul de dată: arată ca AppTextField (eticheta, căsuța, ajutorul sau eroarea), dar în loc de
// tastatură deschide AppDatePickerSheet (rolele zi / lună / an).
//   AppDateField {
//       id: birthDate
//       label: qsTr("Date of birth")
//       maximumDate: new Date()
//       errorText: page.birthDateError
//       onPicked: page.birthDateError = ""
//   }
//   birthDate.hasValue, birthDate.value   // value e o dată invalidă cât nu s-a ales nimic
ColumnLayout {
    id: control

    property string label
    property string placeholderText: qsTr("Choose a date")
    property string helperText
    property string errorText
    property date value
    property int minimumYear: 1900
    property date maximumDate: new Date()
    // Unde se deschid rolele cât nu e aleasă nicio dată.
    property date initialDate: new Date(2000, 0, 1)

    readonly property bool hasValue: !isNaN(value.getTime())
    readonly property bool hasError: errorText !== ""

    // Omul a ales o dată („Done”).
    signal picked()

    function openPicker() {
        sheet.openWith(hasValue ? value : initialDate)
    }

    spacing: Theme.spaceXsPlus

    Text {
        visible: control.label !== ""
        text: control.label
        color: Theme.textSecondary
        font.pixelSize: Theme.fontCaption
        font.weight: Font.DemiBold
    }

    T.AbstractButton {
        id: box
        Layout.fillWidth: true
        implicitHeight: Theme.touchTarget + Theme.spaceXs
        leftPadding: Theme.spaceM
        rightPadding: Theme.spaceM
        onClicked: control.openPicker()

        Accessible.role: Accessible.ComboBox
        Accessible.name: control.label
        Accessible.description: control.hasValue ? Format.longDate(control.value) : control.placeholderText

        background: Rectangle {
            radius: Theme.radiusS
            color: box.down ? Theme.surfaceMuted : Theme.surface
            border.width: sheet.visible || control.hasError ? 2 : 1
            border.color: control.hasError ? Theme.danger
                          : sheet.visible ? Theme.primary : Theme.border
        }

        contentItem: RowLayout {
            spacing: Theme.spaceXsPlus

            Text {
                Layout.fillWidth: true
                text: control.hasValue ? Format.longDate(control.value) : control.placeholderText
                color: control.hasValue ? Theme.textPrimary : Theme.textSecondary
                font.pixelSize: Theme.fontBody
                elide: Text.ElideRight
            }

            // Calendarul
            AppIcon {
                size: 20
                color: Theme.textSecondary
                path: "M 7 3 L 7 7 M 17 3 L 17 7 M 4 10 L 20 10 M 6 5 L 18 5 Q 20 5 20 7 L 20 19 Q 20 21 18 21 L 6 21 Q 4 21 4 19 L 4 7 Q 4 5 6 5 Z"
            }
        }
    }

    Text {
        Layout.fillWidth: true
        visible: text !== ""
        text: control.hasError ? control.errorText : control.helperText
        color: control.hasError ? Theme.danger : Theme.textSecondary
        font.pixelSize: Theme.fontCaption
        wrapMode: Text.WordWrap
    }

    AppDatePickerSheet {
        id: sheet
        title: control.label
        minimumYear: control.minimumYear
        maximumDate: control.maximumDate
        onPicked: (value) => {
            control.value = value
            control.picked()
        }
    }
}
