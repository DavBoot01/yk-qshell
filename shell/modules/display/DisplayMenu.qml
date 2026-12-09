pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Hyprland

import qs.services

// DisplayMenu — the monitors, the night light, idleness and the keyboard, in CenterOverlay ("center-overlay",
// contentId "display"): opened from the power page, the system page, or `qs ipc call display open [view]`.
Singleton {
    id: root

    readonly property Component content: Component { DisplayPanel {} }

    readonly property bool opened: PanelManager.activePanelId === "center-overlay" && PanelManager.activeContentId === "display"

    // "monitors" | "night" | "idle" | "keyboard"
    property string view: "monitors"

    function toggle(screen): void {
        if (root.opened)
            PanelManager.close()
        else
            root.open(screen)
    }

    function open(screen, view): void {
        if (view)
            root.view = view
        PanelManager.open("center-overlay", "display", root.content, screen ?? root.focusedScreen())
    }

    function focusedScreen(): var {
        return Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name)
            ?? (Quickshell.screens.length > 0 ? Quickshell.screens[0] : null)
    }
}
