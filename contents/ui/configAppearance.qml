// © Mayanktaker Computers & Web Development | https://mayanktaker.com
// Appearance configuration page with layout toggles, alert thresholds, theme presets, and custom color pickers

import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import "../code/ThemePresets.js" as ThemePresets

Item {
    id: configAppearanceRoot
    Layout.fillWidth: true
    implicitHeight: formLayout.implicitHeight + 40

    // Configuration property aliases bound automatically via cfg_ prefix to main.xml
    property alias cfg_showTitle: showTitleCheckBox.checked
    property alias cfg_showBorder: showBorderCheckBox.checked
    property alias cfg_showBarIcons: showBarIconsCheckBox.checked
    property alias cfg_showResetTimes: showResetTimesCheckBox.checked
    property alias cfg_showTrend: showTrendCheckBox.checked
    property alias cfg_warnPercent: warnSpinBox.value
    property alias cfg_criticalPercent: criticalSpinBox.value
    property alias cfg_activePreset: activePresetField.text
    property alias cfg_backgroundColor: bgRow.colorValue
    property alias cfg_headerBackgroundColor: headerBgRow.colorValue
    property alias cfg_textColor: textRow.colorValue
    property alias cfg_barColor: barRow.colorValue
    property alias cfg_barSecondaryColor: bar2Row.colorValue
    property alias cfg_accentColor: accentRow.colorValue

    Kirigami.FormLayout {
        id: formLayout
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: 16

        // Hidden text field backing activePreset alias for KQuickConfigModule
        QQC2.TextField {
            id: activePresetField
            visible: false
        }

        // Applies a named preset from ThemePresets.js to all palette fields
        function applyPreset(presetId) {
            var p = ThemePresets.findPreset(presetId);
            if (!p) return;
            cfg_backgroundColor = p.bg;
            cfg_headerBackgroundColor = p.headerBg;
            cfg_textColor = p.text;
            cfg_barColor = p.bar;
            cfg_barSecondaryColor = p.bar2;
            cfg_accentColor = p.accent;
            activePresetField.text = presetId;
        }

        // Header title visibility toggle
        QQC2.CheckBox {
            id: showTitleCheckBox
            Kirigami.FormData.label: i18n("Header Title:")
            text: i18n("Show widget header plan title section")
        }

        // Outer card border toggle
        QQC2.CheckBox {
            id: showBorderCheckBox
            Kirigami.FormData.label: i18n("Outer Border:")
            text: i18n("Enable outer border outline on widget card")
        }

        // Bar icons toggle
        QQC2.CheckBox {
            id: showBarIconsCheckBox
            Kirigami.FormData.label: i18n("Bar Icons:")
            text: i18n("Show icons next to Rolling/Weekly/Monthly labels")
        }

        // Per-window reset countdown toggle
        QQC2.CheckBox {
            id: showResetTimesCheckBox
            Kirigami.FormData.label: i18n("Reset Countdown:")
            text: i18n("Show 'reset in X' countdown next to each usage window")
        }

        // 24-hour trend chart toggle
        QQC2.CheckBox {
            id: showTrendCheckBox
            Kirigami.FormData.label: i18n("Usage Trend:")
            text: i18n("Show the 24-hour trend chart under the usage bars")
        }

        // Warning color threshold spinbox
        RowLayout {
            Kirigami.FormData.label: i18n("Warning Level:")
            spacing: 6

            QQC2.SpinBox {
                id: warnSpinBox
                from: 10
                to: 95
                stepSize: 5
                editable: true
            }

            QQC2.Label {
                text: i18n("% (amber badge & bar text)")
            }
        }

        // Critical color threshold spinbox
        RowLayout {
            Kirigami.FormData.label: i18n("Critical Level:")
            spacing: 6

            QQC2.SpinBox {
                id: criticalSpinBox
                from: 20
                to: 100
                stepSize: 5
                editable: true
            }

            QQC2.Label {
                text: i18n("% (red badge & bar text)")
            }
        }

        // Theme preset combo box populated from ThemePresets.js
        QQC2.ComboBox {
            id: presetCombo
            Kirigami.FormData.label: i18n("Theme Preset:")
            textRole: "text"
            valueRole: "value"
            model: {
                var items = [];
                for (var i = 0; i < ThemePresets.PRESETS.length; i++) {
                    items.push({ text: ThemePresets.PRESETS[i].name, value: ThemePresets.PRESETS[i].id });
                }
                items.push({ text: i18n("Custom Palette"), value: "custom" });
                return items;
            }

            currentIndex: {
                var val = activePresetField.text || "catppuccin_mocha";
                for (var i = 0; i < model.length; i++) {
                    if (model[i].value === val) return i;
                }
                return 0;
            }

            onActivated: {
                activePresetField.text = currentValue;
                if (currentValue !== "custom") {
                    formLayout.applyPreset(currentValue);
                }
            }
        }

        // Background color row
        ColorPickerRow {
            id: bgRow
            Kirigami.FormData.label: i18n("Background Color:")
            dialogTitle: i18n("Select Background Color")
            onColorEdited: activePresetField.text = "custom"
        }

        // Header background color row
        ColorPickerRow {
            id: headerBgRow
            Kirigami.FormData.label: i18n("Header Background:")
            dialogTitle: i18n("Select Header Background Color")
            onColorEdited: activePresetField.text = "custom"
        }

        // Primary text color row
        ColorPickerRow {
            id: textRow
            Kirigami.FormData.label: i18n("Text Color:")
            dialogTitle: i18n("Select Text Color")
            onColorEdited: activePresetField.text = "custom"
        }

        // Bar primary color row
        ColorPickerRow {
            id: barRow
            Kirigami.FormData.label: i18n("Bar Primary Color:")
            dialogTitle: i18n("Select Bar Primary Color")
            onColorEdited: activePresetField.text = "custom"
        }

        // Bar secondary gradient color row
        ColorPickerRow {
            id: bar2Row
            Kirigami.FormData.label: i18n("Bar Secondary Color:")
            dialogTitle: i18n("Select Bar Secondary Color")
            onColorEdited: activePresetField.text = "custom"
        }

        // Accent color row
        ColorPickerRow {
            id: accentRow
            Kirigami.FormData.label: i18n("Accent Color:")
            dialogTitle: i18n("Select Accent Color")
            onColorEdited: activePresetField.text = "custom"
        }
    }
}
