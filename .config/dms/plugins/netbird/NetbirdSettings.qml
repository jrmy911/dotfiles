import QtQuick
import qs.Common
import qs.Widgets
import qs.Modules.Plugins

PluginSettings {
    id: root
    pluginId: "netbird"

    SelectionSetting {
        settingKey: "pollInterval"
        label: I18n.trFor("netbird", "Refresh interval")
        description: I18n.trFor("netbird", "How often to query the NetBird daemon in the background (every 2 s while the panel is open)")
        options: [
            {
                "label": "5 s",
                "value": "5"
            },
            {
                "label": "10 s",
                "value": "10"
            },
            {
                "label": "30 s",
                "value": "30"
            },
            {
                "label": "60 s",
                "value": "60"
            }
        ]
        defaultValue: "10"
    }

    ToggleSetting {
        settingKey: "showPeerCount"
        label: I18n.trFor("netbird", "Show peer count in bar")
        description: I18n.trFor("netbird", "Display online/total peers next to the icon")
        defaultValue: true
    }

    ToggleSetting {
        settingKey: "showIpInBar"
        label: I18n.trFor("netbird", "Show NetBird IP in bar")
        description: I18n.trFor("netbird", "Display this device's NetBird IP instead of the peer count")
        defaultValue: false
    }

    ToggleSetting {
        settingKey: "rightClickToggles"
        label: I18n.trFor("netbird", "Right-click toggles connection")
        description: I18n.trFor("netbird", "Right-click the bar icon to run netbird up / down")
        defaultValue: false
    }
}
