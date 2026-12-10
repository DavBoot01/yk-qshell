pragma ComponentBehavior: Bound

import QtQuick

import qs.themes
import qs.services
import qs.containers
import qs.modules.bar
import qs.modules.network

// WifiGadget — the Wi-Fi's signal, and a VPN up; a click toggles the right panel on its Wi-Fi page
BarChip {
    panelId:        "side-right"
    panelContentId: "wifi"
    panelContent:   BarPanels.rightPanel
    content: Component {
        Row {
            spacing: 4
            WiFiWidget {
                anchors.verticalCenter: parent.verticalCenter
                connected:  Network.connected
                type:       Network.type
                wifiSignal: Network.wifiSignal
            }
            // A VPN is up.
            Text {
                anchors.verticalCenter: parent.verticalCenter
                visible: NetworkSettings.vpnActive !== null
                text: "󰦝"
                color: Theme.colors.primary
                font.family:    Theme.widget.fontFamily
                font.pixelSize: Theme.widget.fontSizeSmall
            }
        }
    }
}
