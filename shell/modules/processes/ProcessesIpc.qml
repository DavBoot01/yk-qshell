pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Io

// ProcessesIpc — the processes in the middle of the screen:
//   qs ipc call processes open | cpu | memory
IpcHandler {
    target: "processes"
    function open(): void { ProcessesMenu.toggle(ProcessesMenu.focusedScreen()) }
    function cpu(): void { ProcessesMenu.open(ProcessesMenu.focusedScreen(), "cpu") }
    function memory(): void { ProcessesMenu.open(ProcessesMenu.focusedScreen(), "memory") }
}
