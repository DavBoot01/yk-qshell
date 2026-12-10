pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Io

// PrintersIpc — the printers:  qs ipc call printers open [printers|jobs]
IpcHandler {
    target: "printers"
    function open(view: string): void { PrintersMenu.open(PrintersMenu.focusedScreen(), view || "printers") }
}
