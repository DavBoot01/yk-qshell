pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell

// The clipboard's history, from the unit clipboard of the shell's application: its stream
// clipboard.history, joined to its question for the present; an entry whole from its question
// clipboard.entry; its commands to copy an entry back, remove it, pin it, clear the history and pause it.
// Nothing here speaks to the compositor.
//
// ── Properties ────────────────────────────────────────────────────────────────
//   ready      — the history is held
//   available  — the Plugin follows a clipboard; `unavailable` says why not
//   entries    — [{id, at, kind: "text"|"image", mime, bytes, preview?, lines?, width?, height?, pinned}],
//                the newest first
//   paused     — nothing copied is kept
//   lastError  — the last command's failure
//
// ── Functions ─────────────────────────────────────────────────────────────────
//   copy(id), copyText(text), remove(id), pin(id, on), clear(withPinned), pause(on), entry(id, done(v))
Singleton {
    id: root

    readonly property string unit: "clipboard"

    readonly property bool ready: _status !== null
    readonly property string error: join.error
    property string lastError: ""

    function initialize(): void {}

    readonly property bool available: _status ? !!_status.available : false
    readonly property string unavailable: _status && _status.unavailable ? _status.unavailable : ""
    readonly property var entries: _status ? (_status.entries ?? []) : []
    readonly property bool paused: _status ? !!_status.paused : false

    function copy(id: int): void { root._command("clipboard.copy", { "id": id }) }
    function copyText(text: string): void { root._command("clipboard.copy", { "text": text }) }
    function remove(id: int): void { root._command("clipboard.remove", { "id": id }) }
    function pin(id: int, on: bool): void { root._command("clipboard.pin", { "id": id, "pinned": on }) }
    function clear(withPinned: bool): void { root._command("clipboard.clear", { "pinned": withPinned }) }
    function pause(on: bool): void { root._command("clipboard.pause", { "paused": on }) }

    // An entry whole: {id, kind, mime, text} or {id, kind, mime, data (base64)}; null where it is gone.
    function entry(id: int, done: var): void {
        Yoke.link.ask(unit, "clipboard.entry", JSON.stringify({ "id": id }), answer => done(Yoke.json(answer)), refusal => done(null))
    }

    property var _status: null

    function _command(type: string, payload: var): void {
        root.lastError = ""
        Yoke.link.command(unit, type, JSON.stringify(payload), ack => {
            if (ack.outcome === "OUTCOME_FAILED")
                root.lastError = ack.line
        }, refusal => {
            root.lastError = refusal.message || refusal.code
        })
    }

    StreamJoin {
        id: join

        unit: root.unit
        stream: "clipboard.history"
        onValue: v => root._status = v
    }
}
