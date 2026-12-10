pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Io


// BluetoothIpc — the Bluetooth manager in the middle of the screen, on the monitor Hyprland has focused:
//   qs ipc call bluetooth toggle | close
//   qs ipc call bluetooth open <devices|nearby|adapter>
//   qs ipc call bluetooth send AA:BB:CC:DD:EE:FF      files chosen, sent to a device
IpcHandler {
    target: "bluetooth"
    function toggle(): void { BluetoothManager.toggle(BluetoothManager.focusedScreen()) }
    function open(view: string): void { BluetoothManager.open(BluetoothManager.focusedScreen(), view) }
    function close(): void { BluetoothManager.close() }
    // Choose files to send to a device: qs ipc call bluetooth send AA:BB:CC:DD:EE:FF
    function send(address: string): void { BluetoothManager.chooseFor(address, BluetoothManager.focusedScreen()) }
}
