pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Hyprland

import qs.services

// SessionMenu — lock, log out, suspend, hibernate, reboot, power off, in CenterOverlay ("center-overlay",
// contentId "session"): opened by the power button at the end of the bar, from the power page, or with
// `qs ipc call session menu`.
Singleton {
    id: root

    readonly property Component content: Component { SessionPanel {} }

    readonly property bool opened: PanelManager.activePanelId === "center-overlay" && PanelManager.activeContentId === "session"

    function toggle(screen): void {
        if (root.opened)
            PanelManager.close()
        else
            root.open(screen)
    }

    function open(screen): void {
        PanelManager.open("center-overlay", "session", root.content, screen ?? root.focusedScreen())
    }

    // The monitor Hyprland has focused; the first screen without one.
    function focusedScreen(): var {
        return Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name)
            ?? (Quickshell.screens.length > 0 ? Quickshell.screens[0] : null)
    }
}
