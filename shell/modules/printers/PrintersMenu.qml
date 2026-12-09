pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Hyprland

import qs.services

// PrintersMenu — the printers and their queue, in CenterOverlay (contentId "printers"): from the bar, the system page, a toast, or `qs ipc call printers open`.
Singleton {
    id: root

    readonly property Component content: Component { PrintersPanel {} }

    readonly property bool opened: PanelManager.activePanelId === "center-overlay" && PanelManager.activeContentId === "printers"

    // "printers" | "jobs"
    property string view: "printers"

    function toggle(screen): void {
        if (root.opened)
            PanelManager.close()
        else
            root.open(screen)
    }

    function open(screen, view): void {
        if (view)
            root.view = view
        PanelManager.open("center-overlay", "printers", root.content, screen ?? root.focusedScreen())
    }

    function focusedScreen(): var {
        return Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name)
            ?? (Quickshell.screens.length > 0 ? Quickshell.screens[0] : null)
    }
}
