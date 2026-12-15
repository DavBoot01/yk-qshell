pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Io

import qs.services
import qs.modules.lock

// SessionIpc — the session menu in the middle of the screen, and its actions straight from a key:
//   qs ipc call session menu
//   qs ipc call session lock | suspend | keepAwake
//   qs ipc call session lockPreview    the lock screen as it would look, without locking; a click or a key closes it
// Log out, reboot and power off go through the menu, which asks once more.
IpcHandler {
    target: "session"
    function menu(): void { SessionMenu.toggle(SessionMenu.focusedScreen()) }
    function lock(): void { LockService.lock() }
    function lockPreview(): void { LockPreview.open() }
    function suspend(): void { SessionService.suspend() }
    function keepAwake(): void { SessionService.setKeepAwake(!SessionService.keepAwake) }
}
