pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell

// The monitors as Hyprland drives them, their power, and the night light, from the unit display of the
// shell's application: its stream display.status joined to its question, and its commands
// display.monitor.set, display.power.set and display.nightlight.set. Nothing here speaks to Hyprland or to
// the outputs' colours.
//
// ── Properties ────────────────────────────────────────────────────────────────
//   available   — Hyprland answers; `reason` says why not
//   monitors    — [{name, description, make, model, mode, modes, width, height, refresh, x, y, scale,
//                  transform, vrr, disabled, power, focused}]
//   night       — the night light: {on, enabled, temperature, schedule: {mode, from, to, latitude,
//                  longitude}, scheduled, forced, supported, reason, outputs, refused}
//   nightOn     — the night light warms the screens now
//
// ── Functions ─────────────────────────────────────────────────────────────────
//   setMonitor(name, {mode?, position?, scale?, transform?, vrr?, disabled?})
//   power(on, name?)               — the monitors, or one, to sleep and back (DPMS)
//   setNight({on?, temperature?, schedule?})
//   toggleNight()
Singleton {
    id: root

    readonly property string unit: "display"
    readonly property bool ready: _status !== null
    readonly property string error: join.error
    property string lastError: ""
    property string busy: ""

    function initialize(): void {}

    readonly property bool available: _status ? !!_status.available : false
    readonly property string reason: _status && _status.reason ? _status.reason : ""
    readonly property var monitors: _status ? (_status.monitors ?? []) : []
    readonly property var night: _status ? (_status.night_light ?? null) : null
    readonly property bool nightOn: night ? !!night.on : false
    readonly property bool nightSupported: night ? night.supported !== false : false

    function setMonitor(name: string, changes: var): void {
        root._command("display.monitor.set", Object.assign({ "name": name }, changes))
    }
    function power(on: bool, name: string): void {
        root._command("display.power.set", name ? { "on": on, "name": name } : { "on": on })
    }
    function setNight(changes: var): void { root._command("display.nightlight.set", changes) }
    function toggleNight(): void { root.setNight({ "on": !root.nightOn }) }

    property var _status: null

    function _command(type: string, payload: var): void {
        root.lastError = ""
        root.busy = type
        Yoke.link.command(root.unit, type, JSON.stringify(payload), ack => {
            root.busy = ""
            if (ack.outcome === "OUTCOME_FAILED")
                root.lastError = ack.line
        }, refusal => {
            root.busy = ""
            root.lastError = refusal.message || refusal.code
        })
    }

    StreamJoin {
        id: join
        unit: root.unit
        stream: "display.status"
        onValue: v => root._status = v
    }
}
