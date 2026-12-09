pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Hyprland

import qs.services

// BarSettings — the bar's settings in the middle of the screen (contentId "bar"): which gadgets, where, and
// how (BarSettingsPanel, over BarConfig). Opened from the "…" bubble, a right click on the
// bar's empty strip, the launcher's actions, and `qs ipc call bar settings`.
Singleton {
    id: root

    readonly property Component content: Component { BarSettingsPanel {} }
    readonly property bool opened: PanelManager.activePanelId === "center-overlay" && PanelManager.activeContentId === "bar"

    function toggle(screen): void {
        if (root.opened)
            PanelManager.close()
        else
            root.open(screen)
    }

    function open(screen): void {
        PanelManager.open("center-overlay", "bar", root.content, screen ?? root.focusedScreen())
    }

    function focusedScreen(): var {
        return Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name)
            ?? (Quickshell.screens.length > 0 ? Quickshell.screens[0] : null)
    }
}
