pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Hyprland

import qs.services

// ProcessesMenu — the processes, in CenterOverlay ("center-overlay", contentId "processes"): opened from the
// system page, a toast of a process hogging the host, or `qs ipc call processes open`.
Singleton {
    id: root

    readonly property Component content: Component { ProcessesPanel {} }

    // The seconds the panel's graphs span: 60, 120 or 300.
    property int span: 120

    readonly property bool opened: PanelManager.activePanelId === "center-overlay" && PanelManager.activeContentId === "processes"

    function toggle(screen): void {
        if (root.opened)
            PanelManager.close()
        else
            root.open(screen)
    }

    // Opens sorted by `sort` where one is given ("cpu", "memory"), and searching `name` where one is.
    function open(screen, sort, name): void {
        if (sort)
            ProcessesService.sort = sort
        ProcessesService.search = name ?? ""
        PanelManager.open("center-overlay", "processes", root.content, screen ?? root.focusedScreen())
    }

    function focusedScreen(): var {
        return Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name)
            ?? (Quickshell.screens.length > 0 ? Quickshell.screens[0] : null)
    }

    // A process's state, as /proc writes it, for a person.
    function state(s: string): string {
        return ({ "R": "running", "S": "sleeping", "D": "waiting on I/O", "Z": "zombie", "T": "stopped",
                  "t": "traced", "I": "idle", "X": "dead" })[s] ?? s
    }
}
