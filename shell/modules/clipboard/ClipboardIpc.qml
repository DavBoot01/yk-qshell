pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Io

import qs.services

// ClipboardIpc — the clipboard's history in the middle of the screen, and its pause:
//   qs ipc call clipboard menu | pause
IpcHandler {
    target: "clipboard"
    function menu(): void { ClipboardMenu.toggle(ClipboardMenu.focusedScreen()) }
    function pause(): void { ClipboardService.pause(!ClipboardService.paused) }
}
