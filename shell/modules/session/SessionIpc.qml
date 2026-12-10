pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Io

import qs.services

// SessionIpc — the session menu in the middle of the screen, and its actions straight from a key:
//   qs ipc call session menu
//   qs ipc call session lock | suspend | keepAwake
// Log out, reboot and power off go through the menu, which asks once more.
IpcHandler {
    target: "session"
    function menu(): void { SessionMenu.toggle(SessionMenu.focusedScreen()) }
    function lock(): void { LockService.lock() }
    function suspend(): void { SessionService.suspend() }
    function keepAwake(): void { SessionService.setKeepAwake(!SessionService.keepAwake) }
}
