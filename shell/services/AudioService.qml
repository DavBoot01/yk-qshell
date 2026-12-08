pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell

// AudioService — the shell's audio, from the unit audio of the shell's application.
//
// The default output and input come from its stream and question audio.status, every change and none lost,
// so a volume or a mute changed anywhere — a key, another mixer — shows at once. Every card, output and
// input come from audio.devices, which flows only while the audio page of the right panel or the mixer is
// open; every application playing or recording from audio.streams, which always flows — it says only what
// changes —, so that the bar shows whoever records from a microphone.
//
// A slider dragged asks for many volumes in a row: for each device or application, the one asked shows at
// once, one command is in flight at a time, and only the last volume asked while it was is sent after it.
//
// ── Properties ────────────────────────────────────────────────────────────────
//   volume   — the default output's volume [0–150], as a person reads it; above 100 = overdrive
//   muted    — true when the default output is muted
//   output   — the default output's name for a person; "" when there is none
//   outputId — the default output's id; -1 when there is none
//   outputForm — what the default output is: "headphones", "headset", "speaker", "hdmi", …; "" when
//              audio does not say (before 0.2.0, or nothing states it)
//   hasInput / inputId / input / inputVolume / inputMuted / inputForm — the default input (microphone)
//   outputs / inputs — [{id, name, description, bus, form, volume_pct, mute, default, card, ports, port}],
//              while the page or the mixer is open; a port is {index, name, description, available, priority}
//   cards    — [{id, name, description, bus, profiles, profile}], idem; a profile is as a port
//   playing / recording — [{id, application, binary, media, volume_pct, mute, output|input}], always
//   recordingApps — the names of the applications recording, each once: the microphone is in use
//   outputLevel — the default output's peak, linear [0–1], about twenty times a second while an application
//              plays (audio.output.level, measured on the output's monitor: never on a microphone); 0 else
//   metering — the levels flow: while the mixer is open
//   lastError — the last command's failure; "" when none
//
// ── API ───────────────────────────────────────────────────────────────────────
//   setVolume(vol)  — the default output's volume (clamped to [0, 150])
//   stepVolume(n)   — n steps of volumeStep up (n > 0) or down, never past 100 by stepping
//   toggleMute()    — toggle the default output's mute
//   toggleInputMute() — toggle the default input's mute
//   volumeOf(id, reported) — the volume to show for a node: the one asked, else the one reported
//   setVolumeOf(id, vol), setMuteOf(id, mute) — any output, input or application
//   setDefault(id)  — make an output or an input the default
//   moveStream(id, to) — play an application on another output, or record it from another input
//   setProfile(card, index) — run a card under one of its profiles
//   setPort(id, index) — put an output or an input on one of its ports
//   levelOf(id) — a node's peak since the last sample, linear [0–1]; -1 when it is not measured
Singleton {
    id: root

    readonly property string unit: "audio"

    property var _output: null

    readonly property int outputId: ready ? _output.id : -1
    readonly property int volume: ready ? volumeOf(_output.id, _output.volume_pct) : 0
    readonly property bool muted: _output ? _output.mute : false
    readonly property string output: _output ? _output.description : ""
    readonly property string outputForm: _output && _output.form ? _output.form : ""

    property var _input: null
    readonly property bool hasInput: _input !== null && _input !== undefined
    readonly property int inputId: hasInput ? _input.id : -1
    readonly property string input: hasInput ? _input.description : ""
    readonly property int inputVolume: hasInput ? volumeOf(_input.id, _input.volume_pct) : 0
    readonly property bool inputMuted: hasInput ? _input.mute : false
    readonly property string inputForm: hasInput && _input.form ? _input.form : ""

    property var outputs: []
    property var inputs: []
    property var cards: []
    property var _levels: ({})
    property real outputLevel: 0
    readonly property var recordingApps: Array.from(new Set(root.recording.map(r => r.application || r.binary || "?")))
    readonly property bool metering: root._mixer
    property var playing: []
    property var recording: []

    property string lastError: ""

    // Percent per wheel notch.
    readonly property int volumeStep: 5
    readonly property int maxVolume: 150

    // ── Lifecycle ─────────────────────────────────────────────────────────────
    readonly property bool ready: _output !== null && _output !== undefined
    readonly property bool loading: !ready && error === ""
    readonly property string error: status.error || (status.joined && !ready ? "No default audio output" : "")

    function initialize(): void {}

    // ── Public API ────────────────────────────────────────────────────────────

    function setVolume(vol: int): void {
        if (root.ready)
            root.setVolumeOf(root._output.id, vol);
    }

    // Stepping stops at 100: past it is overdrive, which the slider reaches on purpose, never a wheel.
    function stepVolume(steps: int): void {
        if (!root.ready || steps === 0)
            return;
        const target = root.volume + steps * root.volumeStep;
        root.setVolume(steps > 0 ? Math.min(target, Math.max(100, root.volume)) : target);
    }

    function toggleMute(): void {
        if (root.ready)
            root.setMuteOf(root._output.id, !root._output.mute);
    }

    function toggleInputMute(): void {
        if (root.hasInput)
            root.setMuteOf(root._input.id, !root._input.mute);
    }

    function volumeOf(id: int, reported: int): int {
        const asked = root._asked[id];
        return asked !== undefined ? asked : reported;
    }

    function setVolumeOf(id: int, vol: int): void {
        if (id < 0)
            return;
        const asked = Object.assign({}, root._asked);
        asked[id] = Math.max(0, Math.min(root.maxVolume, Math.round(vol)));
        root._asked = asked;
        if (root._sending[id] === undefined)
            root._send(id);
    }

    function setMuteOf(id: int, mute: bool): void {
        root._command("audio.mute.set", { "id": id, "mute": mute }, null);
    }

    function setDefault(id: int): void {
        root._command("audio.default.set", { "id": id }, null);
    }

    function moveStream(id: int, to: int): void {
        root._command("audio.stream.move", { "id": id, "to": to }, null);
    }

    function setProfile(card: int, index: int): void {
        root._command("audio.profile.set", { "card": card, "profile": index }, null);
    }

    function levelOf(id: int): real {
        const level = root._levels[id];
        return level === undefined ? -1 : level;
    }

    function setPort(id: int, index: int): void {
        root._command("audio.port.set", { "id": id, "port": index }, null);
    }

    // ── Internals ─────────────────────────────────────────────────────────────

    // By id, the volume last asked and not yet seen reported; and the one in flight.
    property var _asked: ({})
    property var _sending: ({})

    function _command(type: string, payload: var, settled: var): void {
        root.lastError = "";
        Yoke.link.command(unit, type, JSON.stringify(payload), ack => {
            if (ack.outcome === "OUTCOME_FAILED")
                root.lastError = ack.line;
            if (settled)
                settled();
        }, refusal => {
            console.warn("audio: " + type + " refused: " + refusal.code);
            root.lastError = refusal.message || refusal.code;
            if (settled)
                settled();
        });
    }

    function _send(id: int): void {
        const sending = Object.assign({}, root._sending);
        sending[id] = root._asked[id];
        root._sending = sending;
        root._command("audio.volume.set", { "id": id, "volume_pct": sending[id] }, () => root._settled(id));
    }

    function _settled(id: int): void {
        const sent = root._sending[id];
        const sending = Object.assign({}, root._sending);
        delete sending[id];
        root._sending = sending;
        const asked = root._asked[id];
        if (asked !== undefined && asked !== sent)
            root._send(id);
    }

    // What was asked of a node is now what is: what it reports speaks for it again.
    function _seen(nodes: var): void {
        let asked = null;
        for (const n of nodes) {
            if (!n || root._asked[n.id] === undefined || root._sending[n.id] !== undefined)
                continue;
            if (n.volume_pct === root._asked[n.id]) {
                asked = asked ?? Object.assign({}, root._asked);
                delete asked[n.id];
            }
        }
        if (asked)
            root._asked = asked;
    }

    // The audio page or the mixer is open: every card, device and application flows.
    readonly property bool _mixer: PanelManager.activePanelId === "center-overlay" && PanelManager.activeContentId === "mixer"
    readonly property bool _wanted: root._mixer
        || (PanelManager.activePanelId === "side-right" && PanelManager.activeContentId === "audio")

    StreamJoin {
        id: status

        unit: root.unit
        stream: "audio.status"
        onValue: v => {
            root._output = v.output;
            root._input = v.input;
            root._seen([v.output, v.input]);
        }
    }

    StreamJoin {
        unit: root.unit
        stream: "audio.devices"
        wanted: root._wanted
        onValue: v => {
            root.outputs = v.outputs ?? [];
            root.inputs = v.inputs ?? [];
            root.cards = v.cards ?? [];
            root._seen(root.outputs.concat(root.inputs));
        }
    }

    StreamJoin {
        unit: root.unit
        stream: "audio.streams"
        onValue: v => {
            root.playing = v.playing ?? [];
            root.recording = v.recording ?? [];
            root._seen(root.playing.concat(root.recording));
        }
    }

    // The levels flow only while the mixer is open: measuring an input records from it.
    StreamJoin {
        unit: root.unit
        stream: "audio.levels"
        wanted: root._mixer
        onValue: v => root._levels = v.levels ?? {}
    }
    onMeteringChanged: if (!root.metering) root._levels = {}

    StreamJoin {
        unit: root.unit
        stream: "audio.output.level"
        question: ""
        wanted: root.playing.length > 0
        onValue: v => root.outputLevel = v.peak ?? 0
        onWantedChanged: if (!wanted) root.outputLevel = 0
    }

    // Should a node never come back to what was asked — another mixer moved it meanwhile — what it
    // reports speaks again once nothing is in flight for it.
    Timer {
        interval: 600
        running: Object.keys(root._asked).some(id => root._sending[id] === undefined)
        onTriggered: {
            const asked = {};
            for (const id of Object.keys(root._asked))
                if (root._sending[id] !== undefined)
                    asked[id] = root._asked[id];
            root._asked = asked;
        }
    }
}
