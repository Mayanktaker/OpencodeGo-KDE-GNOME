// © Mayanktaker Computers & Web Development | https://mayanktaker.com
// Header component displaying OpenCode Go subscription metadata and usage summary badge

import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.plasma.plasmoid 2.0
import org.kde.plasma.components 3.0 as PlasmaComponents
import org.kde.kirigami as Kirigami
import "../code/api.js" as Api
import "../code/ThemePresets.js" as ThemePresets

Item {
    id: headerRoot

    // Public properties passed from FullRepresentation
    property string planName: "OpenCode Go Usage Tracker"
    property string billingPeriod: "Current Cycle"
    property int usagePercent: 0
    property bool isMock: false
    property bool isLoading: false
    property var usageData: null
    property string errorMessage: ""
    property real uiScale: 1.0
    // Corner radius of the parent card so the full-bleed stripe matches the widget's rounded top
    property real cardCornerRadius: Math.round(12 * uiScale)
    signal requestRefresh()

    // Theme color properties with configurable header background color
    property color textColor: Plasmoid.configuration.textColor || "#cdd6f4"
    property color accentColor: Plasmoid.configuration.accentColor || "#f38ba8"
    property color backgroundColor: Plasmoid.configuration.backgroundColor || "#1e1e2e"
    property color headerBackgroundColor: Plasmoid.configuration.headerBackgroundColor || Qt.darker(backgroundColor, 1.25)

    // Status pill metadata and semantic color shared by the header pill
    readonly property var statusMeta: Api.statusBadgeMeta(headerRoot.usageData, headerRoot.errorMessage)
    readonly property color statusColor: {
        if (statusMeta.tone === "error") return ThemePresets.STATUS_COLORS.critical;
        if (statusMeta.tone === "demo") return ThemePresets.STATUS_COLORS.demo;
        if (statusMeta.tone === "stale") return ThemePresets.STATUS_COLORS.warn;
        return ThemePresets.STATUS_COLORS.live;
    }

    implicitHeight: Math.round(46 * uiScale)
    // Collapse to zero height when the title block is hidden in settings
    height: visible ? implicitHeight : 0
    // Clip the background's corner extension so only the top corners stay rounded
    clip: true

    // Full-bleed header stripe: spans full width, top corners match the card radius, straight bottom edge
    Rectangle {
        width: parent.width
        height: parent.height + headerRoot.cardCornerRadius
        color: headerRoot.headerBackgroundColor
        radius: headerRoot.cardCornerRadius
    }

    // Header inner layout row spanning the visible stripe (sibling of the stripe so it can anchor to headerRoot)
    RowLayout {
        anchors.fill: headerRoot
        anchors.leftMargin: Math.round(10 * uiScale)
        anchors.rightMargin: Math.round(10 * uiScale)
        anchors.topMargin: Math.round(6 * uiScale)
        anchors.bottomMargin: Math.round(6 * uiScale)
        spacing: Math.round(8 * uiScale)

        // Brand icon on the left vertically centered
        Kirigami.Icon {
            source: "com.mayanktaker.opencodego-usage"
            implicitWidth: Math.round(24 * uiScale)
            implicitHeight: Math.round(24 * uiScale)
            Layout.alignment: Qt.AlignVCenter
        }

        // Column containing title "OpenCode Go" and subtitle "Usage Tracker"
        ColumnLayout {
            spacing: 0
            Layout.alignment: Qt.AlignVCenter

            // Title label
            PlasmaComponents.Label {
                text: "OpenCode Go"
                font.bold: true
                font.pixelSize: Math.round(Kirigami.Units.gridUnit * 0.85 * uiScale)
                color: headerRoot.textColor
                Layout.alignment: Qt.AlignLeft
            }

            // Subtitle label
            PlasmaComponents.Label {
                text: "Usage Tracker"
                font.pixelSize: Math.round(Kirigami.Units.gridUnit * 0.52 * uiScale)
                opacity: 0.55
                color: headerRoot.textColor
                Layout.alignment: Qt.AlignLeft
            }
        }

        // Flexible spacer pushing the refresh button to the far right edge
        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true
        }

        // Status pill badge
        Rectangle {
            implicitWidth: statusLabel.implicitWidth + Math.round(10 * uiScale)
            implicitHeight: Math.round(18 * uiScale)
            radius: height / 2
            color: Qt.alpha(headerRoot.statusColor, 0.16)
            border.color: Qt.alpha(headerRoot.statusColor, 0.5)
            border.width: 1
            Layout.alignment: Qt.AlignVCenter

            PlasmaComponents.Label {
                id: statusLabel
                anchors.centerIn: parent
                text: headerRoot.statusMeta.label
                font.pixelSize: Math.round(Kirigami.Units.gridUnit * 0.42 * uiScale)
                font.bold: true
                color: headerRoot.statusColor
            }
        }

        // Action buttons: Open Console, Settings, and Refresh
        Repeater {
            model: [
                { id: "console", icon: "internet-web-browser", tip: i18n("Open OpenCode Console") },
                { id: "settings", icon: "configure", tip: i18n("Widget Settings") },
                { id: "refresh", icon: "view-refresh", tip: i18n("Refresh Now") }
            ]

            Rectangle {
                id: actionBtn
                implicitWidth: Math.round(24 * uiScale)
                implicitHeight: Math.round(24 * uiScale)
                radius: width / 2
                color: btnMouse.containsMouse ? Qt.alpha(headerRoot.accentColor, 0.2) : Qt.alpha(headerRoot.textColor, 0.08)
                border.color: btnMouse.containsMouse ? headerRoot.accentColor : Qt.alpha(headerRoot.textColor, 0.18)
                border.width: 1
                scale: btnMouse.containsMouse ? 1.08 : 1.0
                Layout.alignment: Qt.AlignVCenter
                Accessible.role: Accessible.Button
                Accessible.name: modelData.tip

                Behavior on scale {
                    NumberAnimation { duration: 150; easing.type: Easing.OutQuad }
                }

                Kirigami.Icon {
                    anchors.centerIn: parent
                    implicitWidth: Math.round(12 * uiScale)
                    implicitHeight: Math.round(12 * uiScale)
                    source: modelData.icon
                    color: btnMouse.containsMouse ? headerRoot.accentColor : headerRoot.textColor

                    // Continuous rotation animation on the refresh icon while fetching
                    NumberAnimation on rotation {
                        running: modelData.id === "refresh" && headerRoot.isLoading
                        from: 0
                        to: 360
                        loops: Animation.Infinite
                        duration: 900
                    }
                }

                MouseArea {
                    id: btnMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        if (modelData.id === "console") {
                            Qt.openUrlExternally(Api.consoleUrl(Plasmoid.configuration.workspaceId || ""));
                        } else if (modelData.id === "settings") {
                            var cfgAction = Plasmoid.internalAction("configure");
                            if (cfgAction) cfgAction.trigger();
                        } else {
                            headerRoot.requestRefresh();
                        }
                    }
                }

                QQC2.ToolTip.visible: btnMouse.containsMouse
                QQC2.ToolTip.delay: 100
                QQC2.ToolTip.text: modelData.tip
            }
        }
    }

    // Bottom hairline divider separating the full-bleed header stripe from card content
    Rectangle {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        height: 1
        color: Qt.alpha(headerRoot.textColor, 0.1)
    }
}