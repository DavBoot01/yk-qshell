pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Hyprland

import qs.services

// WeatherMenu — the weather at the place chosen, in CenterOverlay (contentId "weather"): from the clock page, the bar, or `qs ipc call weather open`.
Singleton {
    id: root

    readonly property Component content: Component { WeatherPanel {} }

    readonly property bool opened: PanelManager.activePanelId === "center-overlay" && PanelManager.activeContentId === "weather"

    // "now" | "place"
    property string view: "now"

    function toggle(screen): void {
        if (root.opened)
            PanelManager.close()
        else
            root.open(screen)
    }

    function open(screen, view): void {
        if (view)
            root.view = view
        PanelManager.open("center-overlay", "weather", root.content, screen ?? root.focusedScreen())
    }

    function focusedScreen(): var {
        return Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name)
            ?? (Quickshell.screens.length > 0 ? Quickshell.screens[0] : null)
    }
}
