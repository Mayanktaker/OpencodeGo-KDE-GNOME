// © Mayanktaker Computers & Web Development | https://mayanktaker.com
// Reusable color swatch + hex input + ColorDialog row for Appearance settings

import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import QtQuick.Dialogs
import "../code/ThemePresets.js" as ThemePresets

RowLayout {
    id: colorRow

    // Two-way bound hex string and dialog title
    property string colorValue: ""
    property string dialogTitle: i18n("Select Color")
    // Expose inner TextField for KQuickConfigModule property aliases
    property alias textField: inputField
    // Emitted when user edits hex text or picks a color from the dialog
    signal colorEdited(string newColor)

    spacing: 8

    // Live color preview swatch
    Rectangle {
        implicitWidth: 24
        implicitHeight: 24
        radius: 4
        color: colorRow.colorValue
        border.color: ThemePresets.STATUS_COLORS.swatchBorder
        border.width: 1
    }

    // Keep text field synchronized with programmatic preset updates without breaking bindings
    onColorValueChanged: {
        if (inputField.text !== colorValue) inputField.text = colorValue;
    }

    // Hex color text input
    QQC2.TextField {
        id: inputField
        Layout.fillWidth: true
        Component.onCompleted: text = colorRow.colorValue
        onTextEdited: {
            colorRow.colorValue = text;
            colorRow.colorEdited(text);
        }
    }

    // Native color picker trigger
    QQC2.Button {
        text: i18n("Pick...")
        onClicked: pickerDialog.open()
    }

    // Native Qt ColorDialog
    ColorDialog {
        id: pickerDialog
        title: colorRow.dialogTitle
        selectedColor: colorRow.colorValue
        onAccepted: {
            var hex = selectedColor.toString();
            colorRow.colorValue = hex;
            colorRow.colorEdited(hex);
        }
    }
}
