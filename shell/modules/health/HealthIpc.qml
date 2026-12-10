pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Io

// HealthIpc — the services and the journal in the middle of the screen:
//   qs ipc call health open | services | logs
IpcHandler {
    target: "health"
    function open(): void { HealthMenu.toggle(HealthMenu.focusedScreen()) }
    function services(): void { HealthMenu.open(HealthMenu.focusedScreen(), "services") }
    function logs(): void { HealthMenu.open(HealthMenu.focusedScreen(), "logs") }
}
