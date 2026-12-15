pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io

// Appearance — how the shell lays out what it shows, as the person chose it in the settings (the section
// Appearance), kept in ~/.config/yk-qshell/appearance.json and followed as it changes.
//
// ── Properties ────────────────────────────────────────────────────────────────
//   desktopsPerRow   — the workspaces in a row of the bar's indicator before the next row: 0, all in one
//
// ── Functions ─────────────────────────────────────────────────────────────────
//   setDesktopsPerRow(n)
Singleton {
    id: root

    readonly property int desktopsPerRow: Math.max(0, kept.desktopsPerRow | 0)

    function setDesktopsPerRow(n: int): void { kept.desktopsPerRow = Math.max(0, n) }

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
        }
    }
}
