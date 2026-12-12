pragma ComponentBehavior: Bound

import QtQuick

import qs.themes
import qs.services
import qs.containers

// NetworkGadget — the connection and its traffic; a click opens the centre panel on its "network" page. As
// glass has it (Theme.glass), on one line.
BarChip {
    id: chip
    page: "network"
    content: Theme.glass.enabled ? chip._line : chip._classic

    property Component _classic: Component {
        NetworkWidget {
            connected:     Network.connected
            type:          Network.type
            ssid:          Network.ssid
            wifiSignal:    Network.wifiSignal
            rxBytesPerSec: Network.rxBytesPerSec
            txBytesPerSec: Network.txBytesPerSec
        }
    }
    property Component _line: Component {
        NetworkLine {
            connected:     Network.connected
            type:          Network.type
            ssid:          Network.ssid
            wifiSignal:    Network.wifiSignal
            rxBytesPerSec: Network.rxBytesPerSec
            txBytesPerSec: Network.txBytesPerSec
        }
    }
}
