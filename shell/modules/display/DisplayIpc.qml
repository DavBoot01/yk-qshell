pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Io

import qs.services

// DisplayIpc — the monitors, the night light, idleness and the keyboard:
//   qs ipc call display open [monitors|night|idle|keyboard]
//   qs ipc call display night            — the night light on and off
//   qs ipc call display sleep | wake     — every monitor (DPMS)
//   qs ipc call display idle             — idleness on and off
IpcHandler {
    target: "display"
    function open(view: string): void { DisplayMenu.open(DisplayMenu.focusedScreen(), view || "monitors") }
    function night(): void { DisplayService.toggleNight() }
    function sleep(): void { DisplayService.power(false, "") }
    function wake(): void { DisplayService.power(true, "") }
    function idle(): void { IdleService.set("enabled", !IdleService.enabled) }
}
