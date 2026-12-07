pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Hyprland

import qs.services

// Mixer — the audio mixer, in CenterOverlay ("center-overlay", contentId "mixer"): opened from the audio
// page of the right panel, or with `qs ipc call mixer toggle`.
Singleton {
    id: root

    readonly property Component content: Component { MixerPanel {} }

    readonly property bool opened: PanelManager.activePanelId === "center-overlay" && PanelManager.activeContentId === "mixer"

    // The view shown: "playback" | "recording" | "outputs" | "inputs" | "cards"; kept between openings.
    property string view: "playback"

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
        PanelManager.open("center-overlay", "mixer", root.content, screen ?? root.focusedScreen())
    }

    // The monitor Hyprland has focused; the first screen without one.
    function focusedScreen(): var {
        return Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name)
            ?? (Quickshell.screens.length > 0 ? Quickshell.screens[0] : null)
    }
}
