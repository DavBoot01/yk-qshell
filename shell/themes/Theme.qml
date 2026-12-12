pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Qt.labs.folderlistmodel
import Quickshell
import Quickshell.Io

// Theme — the single source of truth for all visual values in the shell.
//
// Every component reads them through this singleton, by group:
//   Theme.colors.primary        Theme.bar.pill.radius        Theme.animation.duration
//
// ── A theme ───────────────────────────────────────────────────────────────────
// A JSON file: themes/<name>.json, those that come with the shell, and ~/.config/yk-qshell/themes/<name>.json,
// the user's (one of the same name takes the shell's place). Its parts, all optional:
//
//   name      what it is called
//   about     a line on what it looks like
//   palette   the roles it colours (ThemePalette): base, surface, text, textDim, primary, outline, shade,
//             ok, warn, critical, selection — "#rrggbb", or "#aarrggbb" with its opacity first
//   opacity   bar, panel: how opaque the bar's tabs and the panels are, 0–1
//   set       any value of a group by its path, over what the palette gives:
//             { "bar.chip.filled": true, "surface.sheen": 0.1, "widget.colorWarn": "#df8e1d" }
//
// Every colour of the groups follows the palette (ThemeBase); what a theme leaves out is the base theme's.
// A name, a role or a path it gets wrong is told in the log and left out. The file is watched: saved, it
// is applied at once.
//
// ── Choosing one ──────────────────────────────────────────────────────────────
//   qs ipc call theme set catppuccin-latte        qs ipc call theme list
// The choice is kept in ~/.config/yk-qshell/theme.json.
Singleton {
    id: root

    // ── Which ─────────────────────────────────────────────────────────────────
    readonly property string themeName: chosen.name
    // Every theme there is, by name: its file.
    readonly property var themes: {
        const out = {}
        // A folder that is not there is listed as another one: only the files in the folder asked are taken.
        for (const m of [shipped, own])
            for (let i = 0; i < m.count; i++) {
                const file = m.get(i, "filePath")
                if (file.startsWith(m.dir + "/"))
                    out[m.get(i, "fileBaseName")] = file
            }
        return out
    }
    readonly property var names: Object.keys(root.themes).sort()

    // Chooses a theme by name; false when there is none of that name.
    function select(name: string): bool {
        if (!(name in root.themes))
            return false
        chosen.name = name
        return true
    }

    // ── Accessors ─────────────────────────────────────────────────────────────
    // All shell components bind to these properties.
    readonly property ThemePalette        palette:        _active.palette
    readonly property ThemeColors         colors:         _active.colors
    readonly property ThemeRounding       rounding:       _active.rounding
    readonly property ThemeBar            bar:            _active.bar
    readonly property ThemeCenterDropdown centerDropdown: _active.centerDropdown
    readonly property ThemeSidePanel      sidePanel:      _active.sidePanel
    readonly property ThemeBubble         bubble:         _active.bubble
    readonly property ThemeLauncher       launcher:       _active.launcher
    readonly property ThemeSurface        surface:        _active.surface
    readonly property ThemeGlass          glass:          _active.glass
    readonly property ThemeSizes          sizes:          _active.sizes
    readonly property ThemeAnimation      animation:      _active.animation
    readonly property ThemeWidget         widget:         _active.widget

    // ── Building it ───────────────────────────────────────────────────────────
    // The theme in use: the one built from the file, or, until then and when it cannot be read, the base
    // theme's values (ThemePalette's own).
    property ThemeBase _active: _fallback
    ThemeBase { id: _fallback }
    Component { id: built; ThemeBase {} }

    function _build(text: string): void {
        let spec = {}
        try {
            spec = JSON.parse(text)
        } catch (e) {
            console.warn(`theme ${root.themeName}: ${e}`)
        }
        const t = built.createObject(root)
        const warn = what => console.warn(`theme ${root.themeName}: no ${what}, left out`)

        const palette = spec.palette ?? {}
        for (const role of Object.keys(palette)) {
            if (role === "barOpacity" || role === "panelOpacity" || t.palette[role] === undefined)
                warn(`palette role "${role}"`)
            else
                t.palette[role] = palette[role]
        }
        const opacity = spec.opacity ?? {}
        for (const which of Object.keys(opacity)) {
            if (which === "bar" || which === "panel")
                t.palette[which + "Opacity"] = opacity[which]
            else
                warn(`opacity "${which}"`)
        }
        const set = spec.set ?? {}
        for (const path of Object.keys(set)) {
            const parts = path.split(".")
            const last = parts.pop()
            let o = t
            for (const p of parts)
                o = (o !== null && typeof o === "object") ? o[p] : undefined
            if (o === null || typeof o !== "object" || o[last] === undefined || typeof o[last] === "function")
                warn(`value "${path}"`)
            else
                o[last] = set[path]
        }

        const old = root._active
        root._active = t
        if (old !== _fallback)
            old.destroy()
    }

    // ── The files ─────────────────────────────────────────────────────────────
    readonly property string _dir: (Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config") + "/yk-qshell"

    FolderListModel {
        id: shipped
        readonly property string dir: Quickshell.shellDir + "/themes"
        folder: "file://" + dir
        nameFilters: ["*.json"]
        showDirs: false
    }
    FolderListModel {
        id: own
        readonly property string dir: root._dir + "/themes"
        // Once the folder is there (made below): a folder that comes later is not seen.
        folder: made.done ? "file://" + dir : ""
        nameFilters: ["*.json"]
        showDirs: false
    }

    Process {
        id: made
        property bool done: false
        command: ["mkdir", "-p", root._dir + "/themes"]
        running: true
        onExited: made.done = true
    }

    // The theme's file: the user's or the shell's; before the folders are read, the shell's. A file that
    // leaves the folder for a moment (an editor saving by renaming) keeps its place: only another name
    // changes it.
    property string _path: ""
    function _locate(named: bool): void {
        const file = root.themes[root.themeName]
        if (file)
            root._path = file
        else if (named || root._path === "")
            root._path = shipped.dir + "/" + root.themeName + ".json"
    }
    onThemeNameChanged: root._locate(true)
    onThemesChanged:    root._locate(false)

    FileView {
        path: root._path
        blockLoading: true
        watchChanges: true
        onFileChanged: reload()
        onLoaded: root._build(text())
        onLoadFailed: if (root._active !== _fallback) { root._active.destroy(); root._active = _fallback }
    }

    // The choice.
    FileView {
        path: root._dir + "/theme.json"
        blockLoading: true
        watchChanges: true
        onFileChanged: reload()
        onAdapterUpdated: writeAdapter()
        printErrors: false
        JsonAdapter {
            id: chosen
            property string name: "base"
        }
    }
}
