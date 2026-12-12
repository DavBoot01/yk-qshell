pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io

// BarConfig — what the bar shows, where, and how; kept in ~/.config/yk-qshell/bar.json.
//
// ── The gadgets ───────────────────────────────────────────────────────────────
// `gadgets` is the catalogue: every gadget the bar knows, with its name and glyph (the editor's), the zone it
// starts in, and its priority — which give way first when a zone has no room (0–99, the lowest first; 100
// never gives way). What a gadget draws is its module's (AudioGadget in modules/audio…); when it has
// something to show, the bar's catalogue's (main_containers/Bar.qml).
//
// ── The layout ────────────────────────────────────────────────────────────────
// `layout` is { left, center, right }, each the zone's gadgets in order: the catalogue's entry and its `mode`:
//   auto      shown while it has something to show (a second layout, a drive plugged in…), as it was
//   always    shown always, dimmed while it has nothing to show
//   menu      never in the bar: in the zone's "…" bubble
//   off       not shown
// A gadget the file does not name is in its own zone, at the end, `auto`: a new one appears by itself.
//
// ── Groups ────────────────────────────────────────────────────────────────────
// A gadget may name a `group` ("status": the volume, the radios, the battery…): as glass has it
// (Theme.glass), those of a group next to one another in a zone are drawn in one container (BarZone),
// each still opening its own; a group may open a page of its own (`groupPages`: "status" the control
// centre), which its gadgets that open a page open with a left click, their own with a right click.
//
// ── Changing it ───────────────────────────────────────────────────────────────
//   setMode(id, mode)        move(id, zone, index)        step(id, by)        reset()
// Each writes the file at once; the bar follows.
Singleton {
    id: root

    readonly property var zones: ["left", "center", "right"]
    readonly property var modes: ["auto", "always", "menu", "off"]

    readonly property var gadgets: [
        { "id": "launcher",    "name": "Launcher",          "glyph": "󰣇", "zone": "left",   "priority": 100 },
        { "id": "desktops",    "name": "Desktops",          "glyph": "󰍺", "zone": "left",   "priority": 90 },
        { "id": "scratchpads", "name": "Scratchpads",       "glyph": "󰘔", "zone": "left",   "priority": 40 },
        { "id": "storage",     "name": "Disks",             "glyph": "󰋊", "zone": "left",   "priority": 30 },
        { "id": "media",       "name": "Media player",      "glyph": "󰐊", "zone": "left",   "priority": 50 },
        { "id": "camera",      "name": "Camera",            "glyph": "󰄀", "zone": "left",   "priority": 20 },
        { "id": "screen",      "name": "Screenshot",        "glyph": "󰹑", "zone": "left",   "priority": 25 },
        { "id": "clipboard",   "name": "Clipboard",         "glyph": "󰅌", "zone": "left",   "priority": 35 },
        { "id": "system",      "name": "CPU and memory",    "glyph": "󰻠", "zone": "center", "priority": 60 },
        { "id": "sensors",     "name": "Temperatures",      "glyph": "󰔏", "zone": "center", "priority": 45 },
        { "id": "network",     "name": "Network traffic",   "glyph": "󰛳", "zone": "center", "priority": 55 },
        { "id": "audio",       "name": "Volume",            "glyph": "󰕾", "zone": "right",  "priority": 80, "group": "status" },
        { "id": "wifi",        "name": "Wi-Fi",             "glyph": "󰖩", "zone": "right",  "priority": 75, "group": "status" },
        { "id": "bluetooth",   "name": "Bluetooth",         "glyph": "󰂯", "zone": "right",  "priority": 50, "group": "status" },
        { "id": "health",      "name": "Failed services",   "glyph": "󰀦", "zone": "right",  "priority": 70, "group": "status" },
        { "id": "containers",  "name": "Containers",        "glyph": "󰡨", "zone": "right",  "priority": 30, "group": "status" },
        { "id": "updates",     "name": "Updates",           "glyph": "󰚰", "zone": "right",  "priority": 40, "group": "status" },
        { "id": "printers",    "name": "Printers",          "glyph": "󰐪", "zone": "right",  "priority": 30, "group": "status" },
        { "id": "keyboard",    "name": "Keyboard layout",   "glyph": "󰌌", "zone": "right",  "priority": 45, "group": "status" },
        { "id": "weather",     "name": "Weather",           "glyph": "󰖐", "zone": "right",  "priority": 35, "group": "status" },
        { "id": "brightness",  "name": "Brightness",        "glyph": "󰃠", "zone": "right",  "priority": 40, "group": "status" },
        { "id": "battery",     "name": "Battery",           "glyph": "󰁹", "zone": "right",  "priority": 95, "group": "status" },
        { "id": "clock",       "name": "Clock",             "glyph": "󰥔", "zone": "right",  "priority": 100 },
        { "id": "tray",        "name": "Tray",              "glyph": "󰀻", "zone": "right",  "priority": 85 },
        { "id": "power",       "name": "Power",             "glyph": "󰐥", "zone": "right",  "priority": 100 }
    ]

    readonly property var _byId: {
        const by = {}
        for (const g of gadgets)
            by[g.id] = g
        return by
    }
    function gadget(id: string): var { return _byId[id] ?? null }

    // The page a group opens, by group.
    readonly property var groupPages: ({ "status": "control" })

    // A gadget's former names, which a file kept from before may give: the CPU and the memory are one now.
    readonly property var _former: ({ "cpu": "system", "ram": "system" })

    // ── The layout, the file over the catalogue ───────────────────────────────
    readonly property var layout: {
        const out = { "left": [], "center": [], "right": [] }
        const seen = {}
        for (const z of zones) {
            for (const e of (kept[z] ?? [])) {
                const g = _byId[root._former[e?.id] ?? e?.id]
                if (!g || seen[g.id])
                    continue
                seen[g.id] = true
                out[z].push(Object.assign({}, g, { "mode": modes.includes(e.mode) ? e.mode : "auto" }))
            }
        }
        for (const g of gadgets)
            if (!seen[g.id])
                out[g.zone].push(Object.assign({}, g, { "mode": "auto" }))
        return out
    }

    function _write(l: var): void {
        for (const z of zones)
            kept[z] = l[z].map(e => ({ "id": e.id, "mode": e.mode }))
    }
    function _copy(): var {
        return { "left": layout.left.slice(), "center": layout.center.slice(), "right": layout.right.slice() }
    }
    function _find(l: var, id: string): var {
        for (const z of zones) {
            const i = l[z].findIndex(e => e.id === id)
            if (i >= 0)
                return { "zone": z, "index": i }
        }
        return null
    }

    function setMode(id: string, mode: string): void {
        if (!modes.includes(mode))
            return
        const l = _copy()
        const at = _find(l, id)
        if (!at)
            return
        l[at.zone][at.index] = Object.assign({}, l[at.zone][at.index], { "mode": mode })
        _write(l)
    }

    // Into `zone`, at `index` (past the end: last).
    function move(id: string, zone: string, index: int): void {
        if (!zones.includes(zone))
            return
        const l = _copy()
        const at = _find(l, id)
        if (!at)
            return
        const [e] = l[at.zone].splice(at.index, 1)
        l[zone].splice(Math.max(0, Math.min(index, l[zone].length)), 0, e)
        _write(l)
    }

    // One place along its zone; past either end, into the next zone.
    function step(id: string, by: int): void {
        const at = _find(layout, id)
        if (!at)
            return
        const n = layout[at.zone].length
        const to = at.index + by
        if (to >= 0 && to < n) {
            move(id, at.zone, to)
            return
        }
        const zi = zones.indexOf(at.zone) + (by > 0 ? 1 : -1)
        if (zi < 0 || zi >= zones.length)
            return
        move(id, zones[zi], by > 0 ? 0 : layout[zones[zi]].length)
    }

    function reset(): void {
        for (const z of zones)
            kept[z] = []
    }

    // ── The file ──────────────────────────────────────────────────────────────
    readonly property string _dir: (Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config") + "/yk-qshell"

    FileView {
        path: root._dir + "/bar.json"
        watchChanges: true
        onFileChanged: reload()
        onAdapterUpdated: writeAdapter()
        printErrors: false
        Component.onCompleted: Quickshell.execDetached(["mkdir", "-p", root._dir])
        JsonAdapter {
            id: kept
            property var left: []
            property var center: []
            property var right: []
        }
    }
}
