pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Hyprland

import qs.services

// ContainersMenu — the containers and images, in CenterOverlay ("center-overlay", contentId "containers"):
// opened from the bar's chip while one runs, the system page, a toast, or `qs ipc call containers open`.
Singleton {
    id: root

    readonly property Component content: Component { ContainersPanel {} }

    readonly property bool opened: PanelManager.activePanelId === "center-overlay" && PanelManager.activeContentId === "containers"

    // "containers" | "images"
    property string view: "containers"

    function toggle(screen): void {
        if (root.opened)
            PanelManager.close()
        else
            root.open(screen)
    }

    function open(screen, view): void {
        if (view)
            root.view = view
        PanelManager.open("center-overlay", "containers", root.content, screen ?? root.focusedScreen())
    }

    function focusedScreen(): var {
        return Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name)
            ?? (Quickshell.screens.length > 0 ? Quickshell.screens[0] : null)
    }
}
