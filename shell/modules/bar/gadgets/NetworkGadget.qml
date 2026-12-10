pragma ComponentBehavior: Bound

import QtQuick

import qs.services
import qs.containers
import qs.modules.bar
import qs.modules.network

// NetworkGadget — the connection and its traffic; a click opens the centre panel on its "network" page
BarChip {
    panelId:        "center-dropdown"
    panelContentId: "network"
    panelContent:   BarPanels.carousel
    content: Component {
        NetworkWidget {
            connected:     Network.connected
            type:          Network.type
            ssid:          Network.ssid
            wifiSignal:    Network.wifiSignal
            rxBytesPerSec: Network.rxBytesPerSec
            txBytesPerSec: Network.txBytesPerSec
        }
    }
}
