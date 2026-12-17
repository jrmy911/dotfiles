pragma ComponentBehavior: Bound

import QtQuick
import qs.Common
import qs.DCommon.Widgets
import qs.Widgets
import qs.Modules.ControlCenter
import qs.Modules.ControlCenter.Widgets

// Status, toggle and peer list. Non-scrolling: hosts wrap it in a DFlickable.
Column {
    id: panel

    property string searchQuery: ""
    property int filterIndex: 0
    property string expandedIp: ""

    spacing: CcMetrics.detailContentGap

    // Faster polling while visible
    Component.onCompleted: {
        NetbirdService.activeViews++;
        NetbirdService.refresh();
    }
    Component.onDestruction: NetbirdService.activeViews--

    readonly property var filteredPeers: {
        const base = filterIndex === 0 ? NetbirdService.onlinePeers : NetbirdService.peers;
        return NetbirdService.searchPeers(searchQuery, base);
    }

    function statusText() {
        switch (NetbirdService.connState) {
        case "connected":
            return I18n.trFor("netbird", "Connected");
        case "connecting":
            if (NetbirdService.pendingAction === "down")
                return I18n.trFor("netbird", "Disconnecting…");
            return NetbirdService.pendingAction === "up" ? I18n.trFor("netbird", "Connecting… (finish login in browser if asked)") : I18n.trFor("netbird", "Connecting…");
        case "login":
            return I18n.trFor("netbird", "Login required");
        default:
            return I18n.trFor("netbird", "Disconnected");
        }
    }

    function dotColor(peer) {
        if (peer.online)
            return Theme.success;
        if (peer.status === "Connecting")
            return Theme.warning;
        return Theme.surfaceVariantText;
    }

    // ---- not available ----
    CcEmptyState {
        width: parent.width
        visible: !NetbirdService.available
        iconName: "vpn_key_off"
        title: I18n.trFor("netbird", "NetBird not available")
        subtitle: NetbirdService.errorText
    }

    // ---- status + toggle ----
    CcGroup {
        width: parent.width
        visible: NetbirdService.available

        CcToggleRow {
            iconName: NetbirdService.connState === "login" ? "key" : "vpn_lock"
            iconColor: NetbirdService.connected ? Theme.primary : (NetbirdService.connState === "login" ? Theme.warning : Theme.surfaceText)
            text: panel.statusText()
            description: NetbirdService.connected ? NetbirdService.selfFqdn : (NetbirdService.connState === "login" ? I18n.trFor("netbird", "Toggle on to sign in via the browser") : "")
            checked: NetbirdService.connected || NetbirdService.connecting || NetbirdService.pendingAction === "up"
            toggling: NetbirdService.busy
            enabled: !NetbirdService.busy
            onToggled: checked => {
                if (checked)
                    NetbirdService.connect();
                else
                    NetbirdService.disconnect();
            }
        }

        CcListRow {
            visible: NetbirdService.connected && NetbirdService.selfIp !== ""
            iconName: "computer"
            title: NetbirdService.selfHostname
            subtitle: NetbirdService.selfIp + (NetbirdService.profileName ? " • " + I18n.trFor("netbird", "profile: %1").arg(NetbirdService.profileName) : "")
            trailingBadge: I18n.trFor("netbird", "This device")
            trailingBadgeColor: Theme.primary

            DActionButton {
                anchors.verticalCenter: parent.verticalCenter
                buttonSize: Theme.buttonHeightXS
                iconSize: Theme.iconSizeSmall
                iconName: "content_copy"
                iconColor: Theme.surfaceText
                Accessible.name: I18n.tr("Copy")
                onClicked: NetbirdService.copy(NetbirdService.selfIp)
            }
        }

        CcListRow {
            visible: NetbirdService.connected
            iconName: NetbirdService.managementConnected && NetbirdService.signalConnected ? "cloud_done" : "cloud_off"
            title: NetbirdService.hostOf(NetbirdService.managementUrl)
            subtitle: {
                const parts = [];
                parts.push(NetbirdService.managementConnected ? I18n.trFor("netbird", "management ok") : I18n.trFor("netbird", "management unreachable"));
                parts.push(NetbirdService.signalConnected ? I18n.trFor("netbird", "signal ok") : I18n.trFor("netbird", "signal unreachable"));
                parts.push(I18n.trFor("netbird", "relays %1/%2").arg(NetbirdService.relaysAvailable).arg(NetbirdService.relaysTotal));
                if (NetbirdService.sessionExpiresAt)
                    parts.push(I18n.trFor("netbird", "session expires %1").arg(NetbirdService.formatIn(NetbirdService.sessionExpiresAt)));
                return parts.join(" • ");
            }
        }
    }

    // ---- peers ----
    Row {
        width: parent.width
        spacing: Theme.spacingS
        visible: NetbirdService.available && NetbirdService.peerTotal > 0

        DSearchField {
            id: search
            width: parent.width - refreshButton.width - parent.spacing
            placeholderText: I18n.trFor("netbird", "Search peers...")
            text: panel.searchQuery
            onTextEdited: panel.searchQuery = text
        }

        DActionButton {
            id: refreshButton
            anchors.verticalCenter: parent.verticalCenter
            buttonSize: Theme.iconButtonSize
            iconSize: Theme.iconSize
            iconName: "sync"
            iconColor: Theme.surfaceText
            Accessible.name: I18n.trFor("netbird", "Refresh")
            onClicked: NetbirdService.refresh()
        }
    }

    DFilterChips {
        width: parent.width
        visible: NetbirdService.available && NetbirdService.peerTotal > 0
        currentIndex: panel.filterIndex
        showCounts: true
        model: [
            {
                "label": I18n.trFor("netbird", "Online"),
                "count": NetbirdService.peerOnline
            },
            {
                "label": I18n.trFor("netbird", "All"),
                "count": NetbirdService.peerTotal
            }
        ]
        onSelectionChanged: index => panel.filterIndex = index
    }

    CcEmptyState {
        width: parent.width
        visible: NetbirdService.available && panel.filteredPeers.length === 0
        iconName: "devices"
        title: panel.searchQuery.length > 0 ? I18n.trFor("netbird", "No matching peers") : (NetbirdService.connected ? I18n.trFor("netbird", "No peers online") : I18n.trFor("netbird", "Not connected"))
    }

    CcGroup {
        width: parent.width
        visible: NetbirdService.available && panel.filteredPeers.length > 0

        Repeater {
            model: panel.filteredPeers

            CcListRow {
                id: peerRow

                required property var modelData
                readonly property bool isExpanded: panel.expandedIp === modelData.ip

                title: modelData.hostname
                subtitle: {
                    const p = modelData;
                    const parts = [p.ip];
                    if (p.online) {
                        if (p.connectionType)
                            parts.push(p.connectionType === "P2P" ? I18n.trFor("netbird", "direct") : I18n.trFor("netbird", "relayed"));
                        if (p.latencyMs > 0)
                            parts.push(p.latencyMs.toFixed(p.latencyMs < 10 ? 1 : 0) + " ms");
                    } else {
                        parts.push(p.status === "Connecting" ? I18n.trFor("netbird", "connecting") : I18n.trFor("netbird", "offline"));
                    }
                    return parts.join(" • ");
                }
                clickable: true
                onClicked: panel.expandedIp = isExpanded ? "" : modelData.ip

                leading: CcStatusDot {
                    color: panel.dotColor(peerRow.modelData)
                }

                DActionButton {
                    anchors.verticalCenter: parent.verticalCenter
                    buttonSize: Theme.buttonHeightXS
                    iconSize: Theme.iconSizeSmall
                    iconName: "content_copy"
                    iconColor: Theme.surfaceText
                    Accessible.name: I18n.tr("Copy")
                    onClicked: NetbirdService.copy(peerRow.modelData.ip)
                }

                body: Column {
                    width: parent.width
                    spacing: Theme.spacingXS
                    visible: peerRow.isExpanded

                    Row {
                        width: parent.width
                        spacing: Theme.spacingXS

                        StyledText {
                            width: parent.width - copyFqdn.width - parent.spacing
                            anchors.verticalCenter: parent.verticalCenter
                            text: peerRow.modelData.fqdn
                            font.pixelSize: Theme.fontSizeSmall
                            color: Theme.surfaceVariantText
                            elide: Text.ElideRight
                        }

                        DActionButton {
                            id: copyFqdn
                            anchors.verticalCenter: parent.verticalCenter
                            buttonSize: Theme.buttonHeightXS
                            iconSize: Theme.iconSizeSmall
                            iconName: "content_copy"
                            iconColor: Theme.surfaceText
                            Accessible.name: I18n.tr("Copy")
                            onClicked: NetbirdService.copy(peerRow.modelData.fqdn)
                        }
                    }

                    Repeater {
                        model: {
                            const p = peerRow.modelData;
                            const lines = [];
                            if (p.online && p.endpoint)
                                lines.push(I18n.trFor("netbird", "Endpoint: %1").arg(p.endpoint));
                            if (p.online && p.connectionType === "Relayed" && p.relayAddress)
                                lines.push(I18n.trFor("netbird", "Relay: %1").arg(p.relayAddress));
                            if (p.online)
                                lines.push(I18n.trFor("netbird", "Transfer: ↓ %1  ↑ %2").arg(NetbirdService.formatBytes(p.rx)).arg(NetbirdService.formatBytes(p.tx)));
                            if (p.lastHandshake)
                                lines.push(I18n.trFor("netbird", "Last handshake: %1").arg(NetbirdService.formatAgo(p.lastHandshake)));
                            else if (!p.online)
                                lines.push(I18n.trFor("netbird", "Status: %1").arg(p.status));
                            return lines;
                        }

                        StyledText {
                            required property string modelData
                            width: parent.width
                            text: modelData
                            font.pixelSize: Theme.fontSizeSmall
                            color: Theme.surfaceVariantText
                            elide: Text.ElideRight
                        }
                    }
                }
            }
        }
    }
}
