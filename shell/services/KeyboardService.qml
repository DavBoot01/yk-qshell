pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell

// The keyboard's layouts as Hyprland holds them, from the unit keyboard of the shell's application: its
// stream keyboard.status joined to its question, its question keyboard.layouts, and its commands
// keyboard.layout.switch and keyboard.layouts.set. Nothing here speaks to Hyprland.
//
// ── Properties ────────────────────────────────────────────────────────────────
//   layouts     — the layouts the keyboards are given: [{layout, variant}]
//   active      — which, by its place
//   activeName  — as XKB names it: "English (US, intl., with dead keys)"
//   short       — what the bar shows: "US", "IT"
//
// ── Functions ─────────────────────────────────────────────────────────────────
//   next(), previous(), choose(index)
//   setLayouts([{layout, variant}])  — until Hyprland's configuration is read again
//   known(done)                      — every layout XKB knows: done([{layout, name, variants}])
Singleton {
    id: root

    readonly property string unit: "keyboard"
    readonly property bool ready: _status !== null
    readonly property string error: join.error
    property string lastError: ""

    function initialize(): void {}

    readonly property bool available: _status ? !!_status.available : false
    readonly property var layouts: _status ? (_status.layouts ?? []) : []
    readonly property int active: _status ? (_status.active ?? 0) : 0
    readonly property string activeName: _status && _status.active_name ? _status.active_name : ""
    readonly property string short: {
        const l = root.layouts[root.active]
        return l ? l.layout.toUpperCase() + (l.variant ? "·" + l.variant.slice(0, 4) : "") : ""
    }

    function next(): void { root._command("keyboard.layout.switch", { "to": "next" }) }
    function previous(): void { root._command("keyboard.layout.switch", { "to": "prev" }) }
    function choose(index: int): void { root._command("keyboard.layout.switch", { "index": index }) }
    function setLayouts(list: var): void { root._command("keyboard.layouts.set", { "layouts": list }) }

    function known(done: var): void {
        Yoke.link.ask(root.unit, "keyboard.layouts", "{}", a => done(Yoke.json(a)?.layouts ?? []), r => done([]))
    }

    property var _status: null

    function _command(type: string, payload: var): void {
        root.lastError = ""
        Yoke.link.command(root.unit, type, JSON.stringify(payload), ack => {
            if (ack.outcome === "OUTCOME_FAILED")
                root.lastError = ack.line
        }, refusal => root.lastError = refusal.message || refusal.code)
    }

    StreamJoin {
        id: join
        unit: root.unit
        stream: "keyboard.status"
        onValue: v => root._status = v
    }
}
