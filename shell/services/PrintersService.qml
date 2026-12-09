pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell

// The printers CUPS knows and their jobs, from the unit printers of the shell's application: its stream
// printers.status joined to its question, and its commands.
//
// ── Properties ────────────────────────────────────────────────────────────────
//   running     — CUPS runs
//   printers    — [{name, description, location, device, state, job, accepting, message, alerts,
//                  default, troubles: [{severity, text}]}]
//   jobs        — [{id, printer, user, size, submitted}]
//   defaultName — the default printer's name
//   troubled    — how many printers need a hand (a trouble of severity 40)
//
// ── Functions ─────────────────────────────────────────────────────────────────
//   cancel(id), cancelAll(printer), setDefault(name), setEnabled(name, on), testPage(name)
Singleton {
    id: root

    readonly property string unit: "printers"
    readonly property bool ready: _status !== null
    readonly property string error: join.error
    property string lastError: ""
    property string lastDone: ""

    function initialize(): void {}

    readonly property bool running: _status ? !!_status.running : false
    readonly property var printers: _status ? (_status.printers ?? []) : []
    readonly property var jobs: _status ? (_status.jobs ?? []) : []
    readonly property string defaultName: _status && _status.default ? _status.default : ""
    readonly property int troubled: printers.filter(p => (p.troubles ?? []).some(t => t.severity >= 40)).length

    function cancel(id: string): void { root._command("printers.job.cancel", { "id": id }) }
    function cancelAll(printer: string): void { root._command("printers.job.cancel", { "printer": printer }) }
    function setDefault(name: string): void { root._command("printers.default.set", { "name": name }) }
    function setEnabled(name: string, on: bool): void { root._command("printers.enable.set", { "name": name, "on": on }) }
    function testPage(name: string): void { root._command("printers.test", { "name": name }) }

    property var _status: null

    function _command(type: string, payload: var): void {
        root.lastError = ""
        root.lastDone = ""
        Yoke.link.command(root.unit, type, JSON.stringify(payload), ack => {
            if (ack.outcome === "OUTCOME_FAILED")
                root.lastError = ack.line
            else
                root.lastDone = ack.line
        }, refusal => root.lastError = refusal.message || refusal.code)
    }

    StreamJoin {
        id: join
        unit: root.unit
        stream: "printers.status"
        onValue: v => root._status = v
    }
}
