pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Io

// ContainersIpc — the containers and images in the middle of the screen:
//   qs ipc call containers open | images
IpcHandler {
    target: "containers"
    function open(): void { ContainersMenu.toggle(ContainersMenu.focusedScreen()) }
    function images(): void { ContainersMenu.open(ContainersMenu.focusedScreen(), "images") }
}
