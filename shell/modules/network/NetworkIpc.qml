pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Io

import qs.services

// NetworkIpc — the network manager in the middle of the screen, and the VPNs:
//   qs ipc call network manager | wifi
//   qs ipc call network vpn [name]
IpcHandler {
    target: "network"
    function manager(): void { NetworkMenu.toggle(NetworkMenu.focusedScreen()) }
    function wifi(): void { NetworkMenu.open(NetworkMenu.focusedScreen(), "wifi") }
    // A VPN up or down, by its name; with none, the first
    function vpn(name: string): void { NetworkSettings.toggleVpnNamed(name) }
}
