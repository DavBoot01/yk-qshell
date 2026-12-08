pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Hyprland

import qs.services

// BluetoothManager — the Bluetooth manager, in CenterOverlay ("center-overlay", contentId "bluetooth"):
// opened from the Bluetooth page of the right panel, or with `qs ipc call bluetooth toggle`.
Singleton {
    id: root

    readonly property Component content: Component { ManagerPanel {} }

    readonly property bool opened: PanelManager.activePanelId === "center-overlay" && PanelManager.activeContentId === "bluetooth"

    // The view shown: "devices" | "nearby" | "adapter"; kept between openings.
    property string view: "devices"

    // Devices with no name of their own are left out of those in range, as Blueman leaves them by default.
    property bool showUnnamed: false

    function toggle(screen): void {
        if (root.opened)
            PanelManager.close()
        else
            root.open(screen)
    }

    // Opens on `view` where one is given.
    function open(screen, view): void {
        if (view)
            root.view = view
        PanelManager.open("center-overlay", "bluetooth", root.content, screen ?? root.focusedScreen())
    }

    // The monitor Hyprland has focused; the first screen without one.
    function focusedScreen(): var {
        return Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name)
            ?? (Quickshell.screens.length > 0 ? Quickshell.screens[0] : null)
    }
}
