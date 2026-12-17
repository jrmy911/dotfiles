pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.Common
import qs.Services

// One shared instance for every bar pill, popout and Control Center tile.
// Polls `netbird status --json` (a local call to the daemon socket) and
// exposes the parsed state as plain properties.
Singleton {
    id: root

    readonly property string pluginId: "netbird"

    // ---- settings (persisted by DMS, edited in NetbirdSettings.qml) ----
    readonly property var settings: SettingsData.pluginSettings[pluginId] ?? ({})
    readonly property int pollSeconds: Math.max(3, parseInt(settings.pollInterval) || 10)
    readonly property bool showPeerCount: flag("showPeerCount", true)
    readonly property bool showIpInBar: flag("showIpInBar", false)
    readonly property bool rightClickToggles: flag("rightClickToggles", false)

    function flag(key, fallback) {
        const v = settings[key];
        return v === undefined ? fallback : (v === true || v === "true");
    }

    // ---- raw + derived state ----
    property bool available: false        // CLI present and daemon answered
    property string errorText: ""
    property bool busy: false             // an up/down command is running
    property string pendingAction: ""     // "up" | "down" | ""
    property var raw: null

    readonly property string daemonStatus: raw?.daemonStatus ?? ""
    readonly property bool connected: daemonStatus === "Connected"
    readonly property bool connecting: daemonStatus === "Connecting"
    readonly property bool needsLogin: ["NeedsLogin", "LoginFailed", "SessionExpired"].includes(daemonStatus)

    // "connected" | "connecting" | "login" | "disconnected" | "unavailable"
    readonly property string connState: {
        if (!available)
            return "unavailable";
        if (busy || connecting)
            return "connecting";
        if (connected)
            return "connected";
        if (needsLogin)
            return "login";
        return "disconnected";
    }

    readonly property string selfFqdn: raw?.fqdn ?? ""
    readonly property string selfHostname: selfFqdn.split(".")[0] || ""
    readonly property string selfIp: (raw?.netbirdIp ?? "").split("/")[0]
    readonly property string profileName: raw?.profileName ?? ""
    readonly property string daemonVersion: raw?.daemonVersion ?? ""
    readonly property string managementUrl: raw?.management?.url ?? ""
    readonly property bool managementConnected: raw?.management?.connected ?? false
    readonly property string managementError: raw?.management?.error ?? ""
    readonly property bool signalConnected: raw?.signal?.connected ?? false
    readonly property int relaysTotal: raw?.relays?.total ?? 0
    readonly property int relaysAvailable: raw?.relays?.available ?? 0
    readonly property var sessionExpiresAt: parseDate(raw?.sessionExpiresAt)

    readonly property var peers: {
        const list = (raw?.peers?.details ?? []).map(p => ({
                    "hostname": (p.fqdn || "").split(".")[0] || p.netbirdIp,
                    "fqdn": p.fqdn || "",
                    "ip": p.netbirdIp || "",
                    "status": p.status || "",
                    "online": p.status === "Connected",
                    "connectionType": p.connectionType && p.connectionType !== "-" ? p.connectionType : "",
                    "latencyMs": (p.latency || 0) / 1e6,
                    "endpoint": p.iceCandidateEndpoint?.remote || "",
                    "relayAddress": p.relayAddress || "",
                    "lastHandshake": parseDate(p.lastWireguardHandshake),
                    "lastStatusUpdate": parseDate(p.lastStatusUpdate),
                    "rx": p.transferReceived || 0,
                    "tx": p.transferSent || 0
                }));
        // online first, then alphabetical, so the list does not jump around
        return list.sort((a, b) => (b.online - a.online) || a.hostname.localeCompare(b.hostname));
    }
    readonly property var onlinePeers: peers.filter(p => p.online)
    readonly property int peerTotal: peers.length
    readonly property int peerOnline: onlinePeers.length

    // ---- polling ----
    // Views (popout, CC detail) register while open so we poll faster.
    property int activeViews: 0

    Timer {
        interval: root.activeViews > 0 ? 2000 : root.pollSeconds * 1000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: root.refresh()
    }

    function refresh() {
        Proc.runCommand("netbird.status", ["sh", "-c", "command -v netbird >/dev/null 2>&1 || exit 127; exec netbird status --json 2>/dev/null"], (out, code) => {
            if (code === 127) {
                root.available = false;
                root.errorText = I18n.trFor("netbird", "The netbird CLI was not found in PATH");
                root.raw = null;
                return;
            }
            let parsed = null;
            try {
                parsed = JSON.parse(out);
            } catch (e) {
                parsed = null;
            }
            if (code !== 0 || !parsed) {
                root.available = false;
                root.errorText = I18n.trFor("netbird", "The NetBird daemon is not responding. Is the netbird service running?");
                root.raw = null;
                return;
            }
            root.available = true;
            root.errorText = "";
            root.raw = parsed;
        }, 0, 8000);
    }

    // `up` may wait for an SSO login in the browser, so give it time.
    function connect() {
        run("up", ["netbird", "up"], 180000);
    }

    function disconnect() {
        run("down", ["netbird", "down"], 30000);
    }

    function toggle() {
        if (!available || busy)
            return;
        if (connected || connecting)
            disconnect();
        else
            connect();
    }

    function run(action, cmd, timeoutMs) {
        if (busy)
            return;
        busy = true;
        pendingAction = action;
        // 2>&1 so error messages from the CLI reach the toast
        const shellCmd = cmd.map(a => "'" + a.replace(/'/g, "'\\''") + "'").join(" ") + " 2>&1";
        Proc.runCommand("netbird." + action, ["sh", "-c", shellCmd], (out, code) => {
            root.busy = false;
            root.pendingAction = "";
            if (code !== 0) {
                const title = action === "up" ? I18n.trFor("netbird", "NetBird: connect failed") : I18n.trFor("netbird", "NetBird: disconnect failed");
                ToastService.showError(title, (out || "").trim() || ("exit code " + code));
            }
            root.refresh();
        }, 0, timeoutMs);
    }

    function copy(text) {
        if (!text)
            return;
        Quickshell.execDetached(["dms", "cl", "copy", text]);
        ToastService.showInfo(I18n.trFor("netbird", "Copied %1").arg(text));
    }

    // ---- helpers ----
    // Go timestamps carry nanoseconds; JS Date only accepts milliseconds.
    // Zero time ("0001-01-01...") means "never".
    function parseDate(s) {
        if (!s || s.startsWith("0001-"))
            return null;
        const d = new Date(String(s).replace(/(\.\d{3})\d+/, "$1"));
        return isNaN(d.getTime()) ? null : d;
    }

    function formatAgo(date) {
        if (!date)
            return "";
        const sec = Math.max(0, Math.floor((Date.now() - date.getTime()) / 1000));
        if (sec < 60)
            return I18n.trFor("netbird", "%1s ago").arg(sec);
        const min = Math.floor(sec / 60);
        if (min < 60)
            return I18n.trFor("netbird", "%1m ago").arg(min);
        const h = Math.floor(min / 60);
        if (h < 24)
            return I18n.trFor("netbird", "%1h ago").arg(h);
        return I18n.trFor("netbird", "%1d ago").arg(Math.floor(h / 24));
    }

    function formatIn(date) {
        if (!date)
            return "";
        const min = Math.floor((date.getTime() - Date.now()) / 60000);
        if (min < 0)
            return I18n.trFor("netbird", "expired");
        if (min < 60)
            return I18n.trFor("netbird", "in %1m").arg(min);
        const h = Math.floor(min / 60);
        if (h < 48)
            return I18n.trFor("netbird", "in %1h").arg(h);
        return I18n.trFor("netbird", "in %1d").arg(Math.floor(h / 24));
    }

    function formatBytes(n) {
        const units = ["B", "KiB", "MiB", "GiB", "TiB"];
        let i = 0;
        let v = n || 0;
        while (v >= 1024 && i < units.length - 1) {
            v /= 1024;
            i++;
        }
        return (i === 0 ? v : v.toFixed(1)) + " " + units[i];
    }

    function hostOf(url) {
        return (url || "").replace(/^[a-z]+:\/\//, "").replace(/:\d+$/, "");
    }

    function searchPeers(query, list) {
        const q = (query || "").toLowerCase();
        if (!q)
            return list;
        return list.filter(p => p.hostname.toLowerCase().includes(q) || p.fqdn.toLowerCase().includes(q) || p.ip.includes(q));
    }
}
