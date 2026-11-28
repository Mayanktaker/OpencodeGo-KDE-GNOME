// © Mayanktaker Computers & Web Development | https://mayanktaker.com
// Root PlasmoidItem entry point managing state, data fetching timer, notifications, and representations

import QtQuick
import QtQml
import org.kde.plasma.plasmoid 2.0
import org.kde.plasma.core 2.0 as PlasmaCore
import org.kde.plasma.components 3.0 as PlasmaComponents
import "../code/api.js" as Api

PlasmoidItem {
    id: root

    // Shared curl-based network transport (QML XHR cannot send the Cookie header)
    UsageFetcher { id: usageFetcher }

    // Disable default Plasma popup frame to eliminate unwanted outer borders
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground

    // State properties storing loaded usage data and UI flags
    property var usageData: null
    property int usagePercent: 0
    property bool isLoading: false
    property string errorMessage: ""
    property int lastAlertedPercent: 0
    // Local history store (trend chart + burn-rate chips), persisted in the config
    property var historyStore: ({ ws: "", samples: [] })
    // Badge window shared by the panel pill, the tray badge and the tooltip
    readonly property string trayMetric: Plasmoid.configuration.trayMetric || "weekly"
    // Effective session cookie resolved from the system keyring (config.authCookie is only a legacy fallback)
    property string sessionCookie: ""
    // Guards the programmatic config clear that follows a successful keyring migration
    property bool authCookieSyncing: false

    // Hover tooltip served by both the panel and the system tray (windows + reset countdowns).
    // These are PlasmoidItem properties — assigning them via the Plasmoid.* attached
    // object fails at load time because Plasma::Applet has no such members.
    toolTipMainText: Api.trayTooltipMain(usageData, trayMetric, errorMessage)
    toolTipSubText: Api.trayTooltipSub(usageData, trayMetric, errorMessage)

    // Compact representation for panel and system tray placement
    compactRepresentation: Component {
        CompactRepresentation {
            usageData: root.usageData
            errorMessage: root.errorMessage
            isLoading: root.isLoading
            onRequestRefresh: root.refreshData()
        }
    }

    // Right-click entries shared by the panel widget and the tray icon
    Plasmoid.contextualActions: [
        PlasmaCore.Action {
            text: i18n("Refresh now")
            icon.name: "view-refresh"
            onTriggered: root.refreshData()
        },
        PlasmaCore.Action {
            text: i18n("Open OpenCode Console")
            icon.name: "internet-web-browser"
            onTriggered: Qt.openUrlExternally(Api.consoleUrl(Plasmoid.configuration.workspaceId || ""))
        }
    ]

    // Full representation component for expanded desktop popup view
    fullRepresentation: Component {
        FullRepresentation {
            usageData: root.usageData
            usagePercent: root.usagePercent
            errorMessage: root.errorMessage
            isLoading: root.isLoading
            historyStore: root.historyStore
            onRequestRefresh: root.refreshData()
        }
    }

    // Loads the persisted history for the current workspace (a new id resets the series)
    // and restores the newest snapshot as stale until the first live fetch completes
    function loadHistory() {
        var wsId = Api.extractWorkspaceId(Plasmoid.configuration.workspaceId || "");
        historyStore = Api.historyFromConfig(Plasmoid.configuration.usageHistory || "", wsId);
        if (!usageData && Plasmoid.configuration.enableHistory !== false) {
            var snap = Api.historySnapshotData(historyStore, wsId);
            if (snap) {
                usageData = snap;
                usagePercent = snap.usagePercent || 0;
            }
        }
    }

    // Resolves the effective session cookie: keyring first, then migrate a legacy
    // config value into the keyring and clear the plaintext copy. onDone runs after.
    function resolveSessionCookie(onDone) {
        var ws = Api.extractWorkspaceId(Plasmoid.configuration.workspaceId || "");
        if (!ws) {
            sessionCookie = "";
            if (onDone) onDone();
            return;
        }
        usageFetcher.exec(Api.keyringLookupCommand(ws), function(stdout) {
            var secret = String(stdout || "").trim();
            if (secret) {
                sessionCookie = secret;
                if (onDone) onDone();
                return;
            }
            var legacy = String(Plasmoid.configuration.authCookie || "").trim();
            if (!legacy) {
                sessionCookie = "";
                if (onDone) onDone();
                return;
            }
            usageFetcher.exec(Api.keyringStoreCommand(ws, legacy), function(stdout, stderr, exitCode) {
                if (exitCode === 0) {
                    sessionCookie = legacy;
                    authCookieSyncing = true;
                    Plasmoid.configuration.authCookie = "";
                    authCookieSyncing = false;
                } else {
                    sessionCookie = legacy;
                }
                if (onDone) onDone();
            });
        });
    }

    // Function to execute async usage data refresh from OpenCode API
    function refreshData() {
        isLoading = true;
        errorMessage = "";
        
        var wsId = Plasmoid.configuration.workspaceId || "";
        var cookie = sessionCookie;

        usageFetcher.fetch(wsId, cookie, function(err, data) {
            isLoading = false;
            if (err) {
                // Transient console outages keep the last known figures on screen
                var hasLiveFigures = usageData && !usageData.isMock;
                if (Api.isTransientError(err) && hasLiveFigures) {
                    errorMessage = "Console temporarily unavailable — showing last known figures.";
                } else {
                    errorMessage = err;
                    // If a real error occurred, clear mock data so the UI doesn't say "Demo Mode"
                    if (usageData && usageData.isMock) {
                        usageData = null;
                        usagePercent = 0;
                    }
                }
                // Send desktop notification on auth/session errors (matched by isAuthError, not substrings)
                var notifyEnabled = Plasmoid.configuration.enableNotifications !== false;
                if (notifyEnabled && Api.isAuthError(err)) {
                    if (typeof Plasmoid.showNotification === "function") {
                        Plasmoid.showNotification("OpenCode Auth Alert", err, "dialog-warning");
                    }
                }
            } else {
                errorMessage = "";
            }
            if (data) {
                usageData = data;
                usagePercent = data.usagePercent || 0;

                // Live figures feed the local trend history; mock data never does,
                // and collection stops entirely when the privacy switch is off
                if (!data.isMock && Plasmoid.configuration.enableHistory !== false) {
                    var wsId = Api.extractWorkspaceId(Plasmoid.configuration.workspaceId || "");
                    historyStore = Api.historyAppend(historyStore, wsId, data, Date.now());
                    var nextJson = JSON.stringify(historyStore);
                    // Persist only when the store actually changed, to spare plasma config churn
                    if (nextJson !== Plasmoid.configuration.usageHistory) {
                        Plasmoid.configuration.usageHistory = nextJson;
                    }
                }

                // Per-window quota alerts with per-meter silencing (parity with the GNOME extension);
                // mock data never alerts and a silenced window neither fires nor re-arms the watermark
                var quotaNotifyEnabled = Plasmoid.configuration.enableNotifications !== false;
                if (quotaNotifyEnabled && !data.isMock) {
                    var threshold = Plasmoid.configuration.notificationThreshold || 80;
                    var hBar = (data.hourly && data.hourly.length) ? data.hourly[0] : null;
                    var wBar = (data.weekly && data.weekly.length) ? data.weekly[0] : null;
                    var mBar = (data.monthly && data.monthly.length) ? data.monthly[0] : null;
                    var hPct = hBar ? Math.round(Number(hBar.value) || 0) : 0;
                    var wPct = (data.usagePercent !== undefined && data.usagePercent !== null)
                        ? Math.round(Number(data.usagePercent) || 0)
                        : (wBar ? Math.round(Number(wBar.value) || 0) : 0);
                    var mPct = mBar ? Math.round(Number(mBar.value) || 0) : 0;
                    var meters = [
                        { name: "Rolling", pct: hPct, on: Plasmoid.configuration.notifyRolling !== false },
                        { name: "Weekly", pct: wPct, on: Plasmoid.configuration.notifyWeekly !== false },
                        { name: "Monthly", pct: mPct, on: Plasmoid.configuration.notifyMonthly !== false }
                    ];
                    var activeMeters = [];
                    var maxPct = 0;
                    var crossed = [];
                    for (var mi = 0; mi < meters.length; mi++) {
                        if (!meters[mi].on) continue;
                        activeMeters.push(meters[mi]);
                        if (meters[mi].pct > maxPct) maxPct = meters[mi].pct;
                        if (meters[mi].pct >= threshold) crossed.push(meters[mi].name + ": " + meters[mi].pct + "%");
                    }
                    if (activeMeters.length) {
                        if (maxPct >= threshold && lastAlertedPercent < threshold) {
                            lastAlertedPercent = maxPct;
                            var quotaMsg = "High usage detected (" + crossed.join(", ") + "). Open the console to top up your limit.";
                            if (typeof Plasmoid.showNotification === "function") {
                                Plasmoid.showNotification("OpenCode Go Quota Warning", quotaMsg, "dialog-warning");
                            } else if (typeof root.showPassiveNotification === "function") {
                                root.showPassiveNotification(quotaMsg, "short", "dialog-warning");
                            }
                            console.warn("OpenCode Go Quota Warning: " + quotaMsg);
                        } else if (maxPct >= 95 && lastAlertedPercent < 95) {
                            lastAlertedPercent = 95;
                            var criticalMsg = "Usage capacity has reached " + maxPct + "%. Check OpenCode Go console.";
                            if (typeof Plasmoid.showNotification === "function") {
                                Plasmoid.showNotification("OpenCode Go Quota Critical", criticalMsg, "dialog-warning");
                            }
                            console.warn("OpenCode Go Quota Critical: " + criticalMsg);
                        } else if (maxPct < threshold) {
                            lastAlertedPercent = 0;
                        }
                    }
                }
            }
        });
    }

    // Timer handling periodic background data updates
    Timer {
        id: refreshTimer
        interval: Plasmoid.configuration.refreshInterval || 60000
        running: true
        repeat: true
        onTriggered: root.refreshData()
    }

    // Component initialization trigger
    Component.onCompleted: {
        root.loadHistory();
        root.resolveSessionCookie(root.refreshData);
    }

    // Connections listening for configuration updates from settings dialog
    Connections {
        target: Plasmoid.configuration

        // Handler for workspaceId configuration change
        function onWorkspaceIdChanged() {
            root.usageData = null;
            root.usagePercent = 0;
            root.loadHistory();
            root.resolveSessionCookie(root.refreshData);
        }

        // Handler for authCookie configuration change: a fresh pasted value is pushed
        // to the keyring first, then the plaintext config copy is cleared
        function onAuthCookieChanged() {
            if (root.authCookieSyncing) return;
            var legacy = String(Plasmoid.configuration.authCookie || "").trim();
            var ws = Api.extractWorkspaceId(Plasmoid.configuration.workspaceId || "");
            if (legacy && ws) {
                usageFetcher.exec(Api.keyringStoreCommand(ws, legacy), function() {
                    root.sessionCookie = legacy;
                    root.authCookieSyncing = true;
                    Plasmoid.configuration.authCookie = "";
                    root.authCookieSyncing = false;
                    root.refreshData();
                });
                return;
            }
            root.resolveSessionCookie(root.refreshData);
        }

        // Handler for refreshInterval configuration change
        function onRefreshIntervalChanged() {
            refreshTimer.interval = Plasmoid.configuration.refreshInterval || 60000;
            refreshTimer.restart();
        }
    }
}
