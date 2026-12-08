pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Hyprland

import qs.services

// HealthMenu — the host's services and journal, in CenterOverlay ("center-overlay", contentId "health"):
// opened from the system page, the bar's warning of a failed unit, a toast, or `qs ipc call health open`.
Singleton {
    id: root

    readonly property Component content: Component { HealthPanel {} }

    readonly property bool opened: PanelManager.activePanelId === "center-overlay" && PanelManager.activeContentId === "health"

    // "services" | "logs"
    property string view: "services"

    function toggle(screen): void {
        if (root.opened)
            PanelManager.close()
        else
            root.open(screen)
    }

    function open(screen, view): void {
        if (view)
            root.view = view
        PanelManager.open("center-overlay", "health", root.content, screen ?? root.focusedScreen())
    }

    // The journal of one unit.
    function logsOf(unit: string, screen): void {
        HealthService.unit = unit
        root.open(screen, "logs")
    }

    function focusedScreen(): var {
        return Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name)
            ?? (Quickshell.screens.length > 0 ? Quickshell.screens[0] : null)
    }

    // A unit's state as a colour's name: "ok", "off", "busy", "bad".
    function tone(active: string): string {
        return active === "active" ? "ok" : active === "failed" ? "bad"
             : active === "activating" || active === "deactivating" || active === "reloading" ? "busy" : "off"
    }
}
