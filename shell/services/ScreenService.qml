pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io

// Stills and recordings of the screen, from the unit screen of the shell's application: its stream
// screen.status, joined to its question for the present, and its commands screen.shot,
// screen.record.start and screen.record.stop. Nothing here runs grim or a recorder.
//
// ── Properties ────────────────────────────────────────────────────────────────
//   canRecord      — a recording can be made (the recorder is installed)
//   recordingNow   — one is being made; recordSeconds, how long since
//   busy           — a still or a recording on its way (an area being drawn)
//   countdown      — the seconds before a still or a recording; countdownFor: "shot" | "record"
//   lastPath       — the last file made
//   target ("screen" | "area" | "all"), shotDelay, recordDelay, copy, audio, edit — the options, kept;
//                    with edit, a still is drawn on (ScreenEditor) before it is kept and copied
//
// ── Functions ─────────────────────────────────────────────────────────────────
//   shot(output), startRecording(output), stopRecording(), cancelCountdown()
//     output — the screen's name, for the target "screen"
//   setOption(key, value), openFile(path), openFolder(kind: "shot" | "recording")
//
// `failed(line)` says a command that failed, for the bubble; what was made arrives as occurrences.
// `shotTaken(path)` says a still this shell asked for, once written; `edited(path, changed)` says it was
// kept, drawn on or not, once the editor closed: it is then put on the clipboard where asked.
Singleton {
    id: root

    readonly property string unit: "screen"
    readonly property bool ready: _status !== null
    readonly property string error: join.error
    property string lastError: ""

    function initialize(): void {}

    signal failed(string line)
    signal shotTaken(string path)
    signal edited(string path, bool changed)

    onEdited: (path, changed) => { if (root.copy) root.copyFile(path) }

    function copyFile(path: string): void {
        Quickshell.execDetached(["sh", "-c", "exec wl-copy --type image/png < \"$1\"", "sh", path])
    }

    readonly property bool canRecord: _status ? _status.can_record === true : false
    readonly property bool busy: _status ? _status.busy === true : false
    readonly property var recording: _status ? _status.recording : null
    readonly property bool recordingNow: recording !== null && recording !== undefined
    readonly property string lastPath: _status && _status.last ? _status.last.path : ""

    property real _now: Date.now()
    Timer {
        interval: 1000
        repeat: true
        running: root.recordingNow
        triggeredOnStart: true
        onTriggered: root._now = Date.now()
    }
    readonly property int recordSeconds: recordingNow ? Math.max(0, Math.floor((_now - recording.since) / 1000)) : 0

    readonly property string target: kept.target
    readonly property int shotDelay: kept.shotDelay
    readonly property int recordDelay: kept.recordDelay
    readonly property bool copy: kept.copy
    readonly property bool audio: kept.audio
    readonly property bool edit: kept.edit
    function setOption(key: string, value: var): void { kept[key] = value }

    property int countdown: 0
    property string countdownFor: ""

    function shot(output: string): void {
        if (root.countdown > 0 || root.busy)
            return
        root._output = output
        root._count_down("shot", root.shotDelay)
    }

    function startRecording(output: string): void {
        if (root.countdown > 0 || root.recordingNow || root.busy)
            return
        root._output = output
        root._count_down("record", root.recordDelay)
    }

    function stopRecording(): void {
        root.cancelCountdown()
        if (root.recordingNow)
            root._command("screen.record.stop", {})
    }

    function cancelCountdown(): void {
        ticker.stop()
        root.countdown = 0
        root.countdownFor = ""
    }

    function openFile(path: string): void { Quickshell.execDetached(["xdg-open", path]) }
    function openFolder(kind: string): void {
        if (root._status)
            Quickshell.execDetached(["xdg-open", kind === "shot" ? root._status.pictures : root._status.videos])
    }

    // ── Internals ─────────────────────────────────────────────────────────────
    property var _status: null
    property string _output: ""

    function _count_down(what: string, seconds: int): void {
        root.countdownFor = what
        // A moment, always: whatever asked — the bubble — is gone from the screen first.
        root.countdown = Math.max(0, seconds)
        if (seconds <= 0)
            settle.restart()
        else
            ticker.restart()
    }

    Timer {
        id: ticker
        interval: 1000
        repeat: true
        onTriggered: {
            root.countdown--
            if (root.countdown <= 0) {
                ticker.stop()
                settle.restart()
            }
        }
    }

    // The bubble's closing runs its course before the screen is taken.
    Timer {
        id: settle
        interval: 350
        onTriggered: root._go()
    }

    function _go(): void {
        const what = root.countdownFor
        root.countdownFor = ""
        const payload = { "target": root.target }
        if (root.target === "screen")
            payload.output = root._output
        if (what === "shot") {
            // Drawn on first: it is copied once kept, as it is then.
            payload.copy = root.copy && !root.edit
            root._command("screen.shot", payload)
        } else if (what === "record") {
            payload.audio = root.audio
            root._command("screen.record.start", payload)
        }
    }

    function _command(type: string, payload: var): void {
        Yoke.link.command(root.unit, type, JSON.stringify(payload), ack => {
            const failed = ack.outcome === "OUTCOME_FAILED"
            if (!failed && type === "screen.shot")
                root.shotTaken(ack.line.replace(/ \(on the clipboard\)$/, ""))
            root.lastError = failed && !ack.line.startsWith("cancelled") ? ack.line : ""
            if (root.lastError !== "")
                root.failed(root.lastError)
        }, refusal => {
            root.lastError = refusal.message || refusal.code
            root.failed(root.lastError)
        })
    }

    StreamJoin {
        id: join
        unit: root.unit
        stream: "screen.status"
        onValue: v => root._status = v
    }

    readonly property string _stateDir: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/yk-qshell"

    FileView {
        id: store
        path: root._stateDir + "/screen.json"
        watchChanges: true
        onFileChanged: reload()
        onAdapterUpdated: writeAdapter()
        printErrors: false
        JsonAdapter {
            id: kept
            property string target: "screen"
            property int shotDelay: 0
            property int recordDelay: 3
            property bool copy: true
            property bool audio: false
            property bool edit: true
        }
    }
}
