pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell

// The host's containers, from the unit containers of the shell's application (the Plugin
// com.yoke.containers, over Docker's or Podman's API socket): the engine and its counts, always; every
// container and every image while the manager shows them; a container's output and the engine's record of
// it on demand; and the commands. Nothing here speaks to the engine.
//
// ── Properties ────────────────────────────────────────────────────────────────
//   status      — {engine, version, reachable, reason, rootless, containers, running, paused, stopped, images}
//   reachable   — an engine answers
//   containers  — [{id, name, names, image, image_id, command, created, state, status, health, ports, protected}]
//   images      — [{id, tags, size, created, containers, protected}]
//   wanted      — the manager is open: the lists flow
//   busy, lastError, lastDone
//
// ── Functions ─────────────────────────────────────────────────────────────────
//   act(verb, id, extra) — verb: start, stop, restart, pause, unpause, kill, remove
//   pull(reference), removeImage(id, force), logs(id, tail, done(lines)), inspect(id, kind, done(v))
Singleton {
    id: root

    readonly property string unit: "containers"

    function initialize(): void {}

    property bool wanted: false

    property var status: null
    readonly property bool reachable: root.status !== null && !!root.status.reachable
    readonly property int running: root.status ? root.status.running ?? 0 : 0
    property var containers: []
    property var images: []
    readonly property string error: join.error
    property string busy: ""
    property string lastError: ""
    property string lastDone: ""

    function act(verb: string, id: string, extra: var): void {
        root._command("containers." + verb, Object.assign({ "id": id }, extra ?? {}), id)
    }

    function pull(reference: string): void {
        root._command("containers.image.pull", { "reference": reference }, "pull:" + reference)
    }

    function removeImage(id: string, force: bool): void {
        root._command("containers.image.remove", { "id": id, "force": force }, id)
    }

    // A container's last lines: [{stream: "stdout" | "stderr", text}].
    function logs(id: string, tail: int, done: var): void {
        Yoke.link.ask(unit, "containers.logs", JSON.stringify({ "id": id, "tail": tail }), answer => {
            const v = Yoke.json(answer)
            done(v ? v.lines ?? [] : [])
        }, refusal => done([{ "stream": "stderr", "text": refusal.message || refusal.code }]))
    }

    // The engine's record of a container or an image, as it keeps it.
    function inspect(id: string, kind: string, done: var): void {
        Yoke.link.ask(unit, "containers.inspect", JSON.stringify({ "id": id, "kind": kind }), answer => {
            const v = Yoke.json(answer)
            done(v ? v.inspect : null)
        }, refusal => done(null))
    }

    function _command(type: string, payload: var, on: string): void {
        root.lastError = ""
        root.lastDone = ""
        root.busy = on
        Yoke.link.command(unit, type, JSON.stringify(payload), ack => {
            if (ack.outcome === "OUTCOME_ACCEPTED") {
                root.lastDone = ack.line
                return
            }
            root.busy = ""
            if (ack.outcome === "OUTCOME_FAILED")
                root.lastError = ack.line
            else
                root.lastDone = ack.line
        }, refusal => {
            root.busy = ""
            root.lastError = refusal.message || refusal.code
        })
    }

    // A command acknowledged as still running — a pull — has ended.
    Connections {
        target: Yoke.link
        function onReceived(e: var): void {
            if (e.type !== "unit.occurrence.reported" || e.occurrence !== "containers.job.finished")
                return
            const d = e.detail ? Yoke.json(e.detail) : null
            root.busy = ""
            if (d && d.failed)
                root.lastError = d.line ?? e.line
            else
                root.lastDone = (d && d.line) || e.line || ""
        }
    }

    // The manager closed for a minute, the lists are let go; opened again, the streams state them anew.
    Timer {
        interval: 60000
        running: !root.wanted && (root.containers.length > 0 || root.images.length > 0)
        onTriggered: {
            root.containers = []
            root.images = []
        }
    }

    StreamJoin {
        id: join
        unit: root.unit
        stream: "containers.status"
        onValue: v => root.status = v
    }

    StreamJoin {
        unit: root.unit
        stream: "containers.list"
        wanted: root.wanted
        onValue: v => root.containers = v.containers ?? []
    }

    StreamJoin {
        unit: root.unit
        stream: "containers.images"
        wanted: root.wanted
        onValue: v => root.images = v.images ?? []
    }
}
