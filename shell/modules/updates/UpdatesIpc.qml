pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Io

import qs.services

// UpdatesIpc — what waits to be installed:  qs ipc call updates open [packages|news] | check | upgrade
IpcHandler {
    target: "updates"
    function open(view: string): void { UpdatesMenu.open(UpdatesMenu.focusedScreen(), view || "packages") }
    function check(): void { UpdatesService.check() }
    function upgrade(): void { UpdatesService.upgrade() }
}
