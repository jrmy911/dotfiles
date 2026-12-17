pragma ComponentBehavior: Bound

import QtQuick
import qs.Common
import qs.DCommon.Widgets
import qs.Widgets
import qs.Modules.Plugins

PluginComponent {
    id: root

    readonly property string connState: NetbirdService.connState

    readonly property string stateIcon: {
        switch (connState) {
        case "connected":
            return "vpn_lock";
        case "connecting":
            return "sync";
        case "login":
            return "key";
        default:
            return "vpn_key_off";
        }
    }

    readonly property color stateColor: {
        switch (connState) {
        case "connected":
            return Theme.widgetIconColor;
        case "connecting":
            return Theme.primary;
        case "login":
            return Theme.warning;
        default:
            return Theme.surfaceVariantText;
        }
    }

    readonly property string pillText: {
        if (!NetbirdService.connected)
            return "";
        if (NetbirdService.showIpInBar)
            return NetbirdService.selfIp;
        if (NetbirdService.showPeerCount)
            return NetbirdService.peerOnline + "/" + NetbirdService.peerTotal;
        return "";
    }

    // ---- Control Center tile ----
    ccWidgetIcon: stateIcon
    ccWidgetPrimaryText: "NetBird"
    ccWidgetSecondaryText: {
        switch (connState) {
        case "unavailable":
            return I18n.trFor("netbird", "Not available");
        case "connecting":
            return I18n.trFor("netbird", "Connecting…");
        case "login":
            return I18n.trFor("netbird", "Login required");
        case "connected":
            return I18n.trFor("netbird", "%1 of %2 online").arg(NetbirdService.peerOnline).arg(NetbirdService.peerTotal);
        default:
            return I18n.trFor("netbird", "Disconnected");
        }
    }
    ccWidgetIsActive: NetbirdService.connected
    ccDetailHeight: Theme.listItemHeight * 9

    onCcWidgetToggled: NetbirdService.toggle()
    onCcWidgetExpanded: NetbirdService.refresh()

    ccDetailContent: Component {
        DFlickable {
            anchors.fill: parent
            contentHeight: detailPanel.implicitHeight
            clip: true

            NetbirdPanel {
                id: detailPanel
                width: parent.width
            }
        }
    }

    // ---- Bar pill ----
    pillRightClickAction: () => {
        if (NetbirdService.rightClickToggles)
            NetbirdService.toggle();
    }

    component PillContent: Grid {
        property bool vertical: false

        columns: vertical ? 1 : 2
        spacing: Theme.spacingXS
        horizontalItemAlignment: Grid.AlignHCenter
        verticalItemAlignment: Grid.AlignVCenter

        DIcon {
            name: root.stateIcon
            size: root.iconSize
            color: root.stateColor
        }

        StyledText {
            visible: text !== ""
            text: root.pillText
            font.pixelSize: root.textSize
            color: Theme.widgetTextColor
        }
    }

    horizontalBarPill: Component {
        PillContent {}
    }

    verticalBarPill: Component {
        PillContent {
            vertical: true
        }
    }

    // ---- Popout (left click on the pill) ----
    popoutWidth: 440
    popoutHeight: 560

    popoutContent: Component {
        PopoutComponent {
            id: popout

            headerText: "NetBird"
            detailsText: NetbirdService.connected ? NetbirdService.selfFqdn + " • " + NetbirdService.selfIp : ""

            Item {
                width: parent.width
                implicitHeight: root.popoutHeight - popout.headerHeight - popout.detailsHeight - Theme.spacingXL

                DFlickable {
                    anchors.fill: parent
                    contentHeight: popoutPanel.implicitHeight
                    clip: true

                    NetbirdPanel {
                        id: popoutPanel
                        width: parent.width
                    }
                }
            }
        }
    }
}
