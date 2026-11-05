// © Mayanktaker Computers & Web Development | https://mayanktaker.com
// Tray settings page: badge window, badge visibility, hover-to-open, and tray placement help

import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami

Item {
    id: configTrayRoot
    Layout.fillWidth: true
    implicitHeight: formLayout.implicitHeight + 40

    // Configuration property aliases bound automatically via cfg_ prefix to main.xml
    property alias cfg_trayMetric: metricField.text
    property alias cfg_trayShowBadge: showBadgeCheckBox.checked
    property alias cfg_trayHoverOpen: hoverOpenCheckBox.checked

    Kirigami.FormLayout {
        id: formLayout
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: 16

        // Hidden text field backing the String property alias for KQuickConfigModule
        QQC2.TextField {
            id: metricField
            visible: false
        }

        // Badge window selector — which quota the icon shows
        QQC2.ComboBox {
            id: metricCombo
            Kirigami.FormData.label: i18n("Icon Badge Shows:")
            textRole: "text"
            valueRole: "value"
            model: [
                { text: i18n("Weekly quota (default)"), value: "weekly" },
                { text: i18n("Rolling 5-hour quota"), value: "hourly" },
                { text: i18n("Monthly quota"), value: "monthly" },
                { text: i18n("Highest of the three"), value: "all" },
                { text: i18n("No badge — icon only"), value: "none" }
            ]
            currentIndex: {
                var val = metricField.text || "weekly";
                for (var i = 0; i < model.length; i++) {
                    if (model[i].value === val) return i;
                }
                return 0;
            }
            onActivated: metricField.text = currentValue
        }

        // Badge visibility toggle
        QQC2.CheckBox {
            id: showBadgeCheckBox
            Kirigami.FormData.label: i18n("Percentage Badge:")
            text: i18n("Show the usage percentage on the panel and tray icon")
        }

        // Hover-to-open toggle (opt-in, mirrors the GNOME extension)
        QQC2.CheckBox {
            id: hoverOpenCheckBox
            Kirigami.FormData.label: i18n("Hover To Open:")
            text: i18n("Open the usage card when the pointer rests on the icon for a moment")
        }

        // Placement help — the tray entry only appears once the widget is added there
        QQC2.Label {
            Kirigami.FormData.isSection: true
            text: i18n("Using the system tray")
            font.bold: true
        }

        QQC2.Label {
            Kirigami.FormData.label: i18n("Add to tray:")
            Layout.fillWidth: true
            wrapMode: Text.WordWrap
            opacity: 0.8
            text: i18n("Right-click the system tray → Configure System Tray… → Entries, then set this widget to “Always shown” (or “Shown when relevant”). It can stay on the panel at the same time.")
        }

        QQC2.Label {
            Kirigami.FormData.label: i18n("Interactions:")
            Layout.fillWidth: true
            wrapMode: Text.WordWrap
            opacity: 0.8
            text: i18n("Left click opens the usage card, middle click refreshes, and the scroll wheel cycles the badge window. Right click keeps the usual Plasma menu with Refresh now and Open OpenCode Console.")
        }
    }
}
