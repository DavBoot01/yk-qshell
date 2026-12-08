pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Hyprland

import qs.services

// ClipboardMenu — the clipboard's history in CenterOverlay ("center-overlay", contentId "clipboard"):
// opened with `qs ipc call clipboard menu`, which a key of the compositor's calls (Super+V, say).
Singleton {
    id: root

    readonly property Component content: Component { ClipboardPanel {} }

    readonly property bool opened: PanelManager.activePanelId === "center-overlay" && PanelManager.activeContentId === "clipboard"

    function toggle(screen): void {
        if (root.opened)
            PanelManager.close()
        else
            root.open(screen)
    }

    function open(screen): void {
        PanelManager.open("center-overlay", "clipboard", root.content, screen ?? root.focusedScreen())
    }

    function focusedScreen(): var {
        return Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name)
            ?? (Quickshell.screens.length > 0 ? Quickshell.screens[0] : null)
    }
}
