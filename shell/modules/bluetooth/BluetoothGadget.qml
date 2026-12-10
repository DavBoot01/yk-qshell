pragma ComponentBehavior: Bound

import QtQuick

import qs.services
import qs.containers

// BluetoothGadget — the adapter, the devices joined, a pairing asked; a click toggles the right panel on its
// Bluetooth page
BarChip {
    panelId:        "side-right"
    panelContentId: "bluetooth"
    content: Component {
        BluetoothWidget {
            available: BluetoothService.available
            powered:   BluetoothService.powered
            connected: BluetoothService.connected.length
            asking:    BluetoothService.pairing !== null || BluetoothService.offers.length > 0
            progress:  BluetoothService.progress
        }
    }
}
