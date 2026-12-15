pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland

// Appearance — how the shell lays out what it shows, as the person chose it in the settings (the section
// Appearance), kept in ~/.config/yk-qshell/appearance.json and followed as it changes.
//
// ── Properties ────────────────────────────────────────────────────────────────
//   desktopsPerRow   — the workspaces in a row of the bar's indicator before the next row: 0, all in one
//   scaleMin, scaleMax — between which a monitor's scale is
//
// ── Functions ─────────────────────────────────────────────────────────────────
//   setDesktopsPerRow(n)
//   scale(screen)        — how many times its size the shell is drawn on that monitor: 1 unless chosen. The
//                          bar takes it as it is. Read in a binding, it follows the choice
//   panelScale(screen)   — the same for what opens over the screen (the panels, the bubble, what pops up),
//                          no more than leaves it 1280×720 of its own pixels: the settings always fit
//   setScale(screen, by) — 1 forgets it
//
// A monitor is known by Hyprland's description of it — maker, model, serial number —, so that its choice
// follows it to another port, and two of one model have each their own; without one, by its connector.
Singleton {
    id: root

    readonly property int desktopsPerRow: Math.max(0, kept.desktopsPerRow | 0)

    function setDesktopsPerRow(n: int): void { kept.desktopsPerRow = Math.max(0, n) }

    readonly property real scaleMin: 0.5
    readonly property real scaleMax: 3

    function _monitor(screen: var): string {
        return Hyprland.monitors.values.find(m => m.name === screen.name)?.description || screen.name
    }
    function _within(by: var): real {
        const n = Number(by)
        return n > 0 ? Math.max(root.scaleMin, Math.min(root.scaleMax, n)) : 1
    }
    function scale(screen: var): real {
        return screen ? root._within(kept.scale?.[root._monitor(screen)]) : 1
    }
    function panelScale(screen: var): real {
        if (!screen)
            return 1
        return Math.min(root.scale(screen), Math.max(1, Math.min(screen.width / 1280, screen.height / 720)))
    }
    function setScale(screen: var, by: real): void {
        if (!screen)
            return
        const all = Object.assign({}, kept.scale)
        const n = Math.round(root._within(by) * 100) / 100
        if (n === 1)
            delete all[root._monitor(screen)]
        else
            all[root._monitor(screen)] = n
        kept.scale = all
    }

    // ── The file ──────────────────────────────────────────────────────────────
    readonly property string _dir: (Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config") + "/yk-qshell"

    FileView {
        path: root._dir + "/appearance.json"
        watchChanges: true
        onFileChanged: reload()
        onAdapterUpdated: writeAdapter()
        printErrors: false
        Component.onCompleted: Quickshell.execDetached(["mkdir", "-p", root._dir])
        JsonAdapter {
            id: kept
            property int desktopsPerRow: 0
            // By monitor: { "AOC U27V4G6B QABM3HA002578": 1.5 }
            property var scale: ({})
        }
    }
}
