pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Hyprland

import qs.services

// NetworkMenu — the network manager, in CenterOverlay ("center-overlay", contentId "network"): opened from
// the Wi-Fi page of the right panel, or with `qs ipc call network manager`.
Singleton {
    id: root

    readonly property Component content: Component { NetworkPanel {} }

    readonly property bool opened: NetworkSettings.managerOpen

    // A secured network to join, asked from the Wi-Fi page: the Wi-Fi view opens on its passphrase.
    property string askFor: ""

    function toggle(screen): void {
        if (root.opened)
            PanelManager.close()
        else
            root.open(screen)
    }

    // Opens on `view` where one is given.
    function open(screen, view): void {
        if (view)
            NetworkSettings.view = view
        PanelManager.open("center-overlay", "network", root.content, screen ?? root.focusedScreen())
    }

    // Opens the Wi-Fi view on the passphrase of `ssid`.
    function join(ssid: string, screen): void {
        root.askFor = ssid
        root.open(screen, "wifi")
    }

    function focusedScreen(): var {
        return Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name)
            ?? (Quickshell.screens.length > 0 ? Quickshell.screens[0] : null)
    }
}
