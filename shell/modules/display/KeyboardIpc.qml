pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Io

import qs.services

// KeyboardIpc — the keyboard's layout:  qs ipc call keyboard next | previous
IpcHandler {
    target: "keyboard"
    function next(): void { KeyboardService.next() }
    function previous(): void { KeyboardService.previous() }
}
