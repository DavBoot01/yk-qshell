pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Hyprland

import qs.services

// CameraMenu — a look through the camera, in CenterOverlay ("center-overlay", contentId "camera"): to see how
// one looks before a call, from the audio page or `qs ipc call camera open`. The camera is on only while
// it is open.
Singleton {
    id: root

    readonly property Component content: Component { CameraPanel {} }

    readonly property bool opened: PanelManager.activePanelId === "center-overlay" && PanelManager.activeContentId === "camera"

    function toggle(screen): void {
        if (root.opened)
            PanelManager.close()
        else
            root.open(screen)
    }

    function open(screen): void {
        PanelManager.open("center-overlay", "camera", root.content, screen ?? root.focusedScreen())
    }

    function focusedScreen(): var {
        return Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name)
            ?? (Quickshell.screens.length > 0 ? Quickshell.screens[0] : null)
    }
}
