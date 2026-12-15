pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io

// LockSettings — how the lock screen looks, as the person chose it in the settings (the section Lock
// screen), kept in ~/.config/yk-qshell/lock.json and followed as it changes.
//
// ── Properties ────────────────────────────────────────────────────────────────
//   wallpaper      — the image behind the lock, a path; "": the wallpaper of the desktop each monitor shows
//   wallpaperDir   — where the images to choose from are: ~/Pictures/Wallpapers unless the file says another
//
// ── Functions ─────────────────────────────────────────────────────────────────
//   setWallpaper(path)   a path, or "" for the desktop's
Singleton {
    id: root

    readonly property string wallpaper: kept.wallpaper || ""
    readonly property string wallpaperDir: kept.wallpaperDir || (Quickshell.env("HOME") + "/Pictures/Wallpapers")

    function setWallpaper(path: string): void { kept.wallpaper = path }

    // ── The file ──────────────────────────────────────────────────────────────
    readonly property string _dir: (Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config") + "/yk-qshell"

    FileView {
        path: root._dir + "/lock.json"
        watchChanges: true
        onFileChanged: reload()
        onAdapterUpdated: writeAdapter()
        printErrors: false
        Component.onCompleted: Quickshell.execDetached(["mkdir", "-p", root._dir])

        JsonAdapter {
            id: kept
            property string wallpaper: ""
            property string wallpaperDir: ""
        }
    }
}
