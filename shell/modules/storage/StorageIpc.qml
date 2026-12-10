pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Io

// StorageIpc — the storage manager in the middle of the screen:
//   qs ipc call storage open | drives | space | health | bubble (the drives in a bubble at the bar)
IpcHandler {
    target: "storage"
    function open(): void { StorageMenu.toggle(StorageMenu.focusedScreen()) }
    function drives(): void { StorageMenu.open(StorageMenu.focusedScreen(), "drives") }
    function space(): void { StorageMenu.open(StorageMenu.focusedScreen(), "space") }
    function health(): void { StorageMenu.open(StorageMenu.focusedScreen(), "health") }
    function bubble(): string { return StorageBubble.openOn(StorageMenu.focusedScreen()?.name ?? "") }
}
