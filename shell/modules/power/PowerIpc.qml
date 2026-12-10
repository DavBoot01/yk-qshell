pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Io

import qs.services

// PowerIpc — the power profile:  qs ipc call power profile <power-saver|balanced|performance> | cycle | get
IpcHandler {
    target: "power"
    function profile(name: string): void { Battery.setProfile(name) }
    function cycle(): void { Battery.cycleProfile() }
    function get(): string { return Battery.profile }
}
