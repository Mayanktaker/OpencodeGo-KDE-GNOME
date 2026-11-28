// © Mayanktaker Computers & Web Development | https://mayanktaker.com
// Compact representation for the panel and the system tray: icon with a colour-coded usage badge

import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid 2.0
import org.kde.plasma.components 3.0 as PlasmaComponents
import org.kde.kirigami as Kirigami
import "../code/api.js" as Api
import "../code/ThemePresets.js" as ThemePresets

Item {
    id: compactRoot

    // Preferred size for panel layout integration (the tray forces a square cell instead)
    implicitWidth: panelRow.implicitWidth
    implicitHeight: panelRow.implicitHeight
    Layout.minimumWidth: 0
    Layout.minimumHeight: 0

    // State handed down from main.qml
    property var usageData: null
    property string errorMessage: ""
    property bool isLoading: false
    signal requestRefresh()

    // Tray cells are forced square by the system tray while panel applets stay wider than tall
    readonly property bool trayCell: width > 0 && height > 0 && width <= height * 1.35
    // Square side used by the tray rendering, so a stretched cell never distorts the icon
    readonly property real cellSize: Math.min(width, height)
    // Badge window: weekly by default; the scroll wheel cycles and persists it
    readonly property string metric: Plasmoid.configuration.trayMetric || "weekly"
    readonly property bool showBadge: Plasmoid.configuration.trayShowBadge !== false
    // Scroll or hover opening of the card is opt-in (off by default)
    readonly property bool hoverOpen: Plasmoid.configuration.trayHoverOpen === true

    // Percentage of the selected window, -1 when there is no payload yet
    readonly property var metricValue: Api.trayMetricValue(usageData, metric)
    readonly property int percent: metricValue === null ? -1 : Math.round(metricValue)
    // Badge text; a failed fetch without data collapses to an exclamation mark
    readonly property string badgeText: {
        if (errorMessage !== "" && !usageData) return "!";
        return Api.trayBadgeText(usageData, metric, trayCell);
    }
    readonly property bool badgeVisible: showBadge && badgeText !== ""

    // Configurable warning and critical percentage thresholds
    readonly property int warnPercent: Plasmoid.configuration.warnPercent || 75
    readonly property int criticalPercent: Plasmoid.configuration.criticalPercent || 90

    // Computes dynamic status colour based on percentage threshold
    function getBadgeColor(pct) {
        if (pct >= criticalPercent) return ThemePresets.STATUS_COLORS.critical;
        if (pct >= warnPercent) return ThemePresets.STATUS_COLORS.warn;
        return Plasmoid.configuration.accentColor || "#f38ba8";
    }

    // Colour for the badge, red when the fetch failed with nothing cached
    readonly property color badgeColor: {
        if (errorMessage !== "" && !usageData) return ThemePresets.STATUS_COLORS.critical;
        return getBadgeColor(percent);
    }

    // Tray square: branded icon with the percentage badge sitting in its corner
    Item {
        id: traySquare
        anchors.centerIn: parent
        width: compactRoot.cellSize
        height: compactRoot.cellSize
        visible: compactRoot.trayCell

        // Branded symbol, inset slightly so the badge stays legible
        Kirigami.Icon {
            id: trayIcon
            anchors.fill: parent
            anchors.margins: Math.round(parent.width * 0.04)
            source: "com.mayanktaker.opencodego-usage"
            fallback: "office-chart-bar"
        }

        // Corner badge; units are dropped here because a tray cell is barely icon sized
        Rectangle {
            id: trayBadge
            visible: compactRoot.badgeVisible
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            height: Math.max(9, Math.round(parent.height * 0.55))
            width: Math.max(height, trayBadgeText.implicitWidth + Math.round(height * 0.35))
            radius: height / 2
            color: compactRoot.badgeColor
            border.width: 1
            border.color: Qt.alpha("#000000", 0.35)

            // Small colour transition when the usage percent crosses a threshold
            Behavior on color {
                ColorAnimation { duration: 200 }
            }

            Text {
                id: trayBadgeText
                anchors.centerIn: parent
                text: compactRoot.badgeText
                font.pixelSize: Math.max(7, Math.round(compactRoot.cellSize * 0.38))
                font.bold: true
                color: ThemePresets.STATUS_COLORS.badgeInk
            }
        }
    }

    // Panel layout: icon followed by the usage pill (the classic panel look)
    RowLayout {
        id: panelRow
        anchors.centerIn: parent
        spacing: Kirigami.Units.smallSpacing
        visible: !compactRoot.trayCell

        // Plasma system icon component
        Kirigami.Icon {
            id: widgetIcon
            source: "com.mayanktaker.opencodego-usage"
            fallback: "office-chart-bar"
            implicitWidth: Kirigami.Units.iconSizes.smallMedium
            implicitHeight: Kirigami.Units.iconSizes.smallMedium
        }

        // Usage badge indicator container
        Rectangle {
            id: badgeContainer
            visible: compactRoot.badgeVisible
            implicitWidth: badgeLabel.implicitWidth + 8
            implicitHeight: badgeLabel.implicitHeight + 4
            radius: Kirigami.Units.smallSpacing
            color: compactRoot.badgeColor

            // Behavior animation for smooth badge color transitions
            Behavior on color {
                ColorAnimation { duration: 200 }
            }

            // Label displaying the badge value
            PlasmaComponents.Label {
                id: badgeLabel
                anchors.centerIn: parent
                text: compactRoot.badgeText
                font.pixelSize: Kirigami.Units.gridUnit * 0.55
                font.bold: true
                color: ThemePresets.STATUS_COLORS.badgeInk
            }
        }
    }

    // Opens the card on hover (160 ms intent delay) when the user enabled it
    Timer {
        id: hoverTimer
        interval: 160
        repeat: false
        onTriggered: if (!Plasmoid.expanded) Plasmoid.expanded = true
    }

    // Pointer handling: click expands, middle click refreshes, wheel cycles the badge window
    MouseArea {
        id: mouseArea
        anchors.fill: parent
        hoverEnabled: true
        // Right click stays with Plasma so its own context menu keeps working
        acceptedButtons: Qt.LeftButton | Qt.MiddleButton

        onEntered: if (compactRoot.hoverOpen) hoverTimer.restart()
        onExited: hoverTimer.stop()

        onClicked: function(mouse) {
            if (mouse.button === Qt.MiddleButton) {
                compactRoot.requestRefresh();
                return;
            }
            Plasmoid.expanded = !Plasmoid.expanded;
        }

        onWheel: function(wheel) {
            var step = wheel.angleDelta.y >= 0 ? 1 : -1;
            Plasmoid.configuration.trayMetric = Api.nextTrayMetric(compactRoot.metric, step);
            wheel.accepted = true;
        }
    }
}
