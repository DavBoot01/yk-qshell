pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Hyprland

import qs.services

// CameraMenu — the cameras, in CenterOverlay ("center-overlay", contentId "camera"): the picture, which
// camera and how it captures, and its controls; from the bar's camera chip or `qs ipc call camera open`.
// The camera is on only while it is open.
Singleton {
    id: root

    readonly property Component content: Component { CameraPanel {} }

    readonly property bool opened: PanelManager.activePanelId === "center-overlay" && PanelManager.activeContentId === "camera"

    // "camera" | "basic" | "exposure" | "color" | "advanced" | "profiles"
    property string view: "camera"

    function toggle(screen): void {
        if (root.opened)
            PanelManager.close()
        else
            root.open(screen)
    }

    function open(screen, view): void {
        if (view)
            root.view = view
        PanelManager.open("center-overlay", "camera", root.content, screen ?? root.focusedScreen())
    }

    function focusedScreen(): var {
        return Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name)
            ?? (Quickshell.screens.length > 0 ? Quickshell.screens[0] : null)
    }
}
