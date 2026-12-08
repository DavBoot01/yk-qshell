pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Yoke.Interface

// CPU, memory and pressure, from the unit hw-monitor of the shell's application: its streams hw.cpu,
// hw.memory and hw.pressure, one reading a second by default, and its question hw.snapshot for the present.
// Nothing here reads /proc.
//
// It joins the present to what follows without a gap: it opens the deliveries, starts the streams, and
// only then asks the snapshot; frames arriving meanwhile are held, and those at or below the sequence the
// snapshot states for their stream are dropped. On every attachment, the first or one after the Core came
// back, it joins again.
//
// The properties are my-qshell's, so its widgets bind unchanged:
//   cpuTotal, cpuCores, coreCount                                   [0–100]
//   ramUsedPercent, swapUsedPercent                                 [0–100]
//   ramTotalMiB, ramUsedMiB, ramFreeMiB, ramAvailableMiB,
//   ramCachedMiB (Cached + Buffers, as my-qshell counted it), ramBuffersMiB,
//   swapTotalMiB, swapUsedMiB, swapFreeMiB                          MiB
//   ready                                                           both figures arrived at least once
//   stale, staleSeconds                                             no reading for staleAfter seconds, or
//                                                                   none since the shell started: what is
//                                                                   shown is old; the seconds it is
//   cpuFrequencies [MHz a core], cpuFrequencyMHz (their mean)       0 where the kernel has no cpufreq
//   pressure {cpu, memory, io}                                      the share of the last ten seconds some
//                                                                   task waited for each [0–100]; -1 where
//                                                                   the kernel has no PSI
//   load [1, 5, 15 minutes]
//
// ── History ───────────────────────────────────────────────────────────────────
//   cpuHistory, coreHistory[core], ramHistory, swapHistory          [0–100], the oldest first
//   pressureHistory {cpu, memory, io}                               [0–100], the oldest first
//   historyLength                                                   readings kept: five minutes
//   sampled()                                                       after every CPU reading
//
// Kept from the shell's start, whether a graph shows them or not, so that a graph opened shows the minutes
// before it. The arrays grow in place and do not notify: a graph repaints on sampled().
Singleton {
    id: root

    readonly property string unit: "hw-monitor"

    property int cpuTotal: 0
    property var cpuFrequencies: []
    property int cpuFrequencyMHz: 0

    readonly property int historyLength: 300
    property var cpuHistory: []
    property var coreHistory: []
    property var ramHistory: []
    property var swapHistory: []
    property var pressureHistory: ({ "cpu": [], "memory": [], "io": [] })
    signal sampled()

    property var pressure: ({ "cpu": -1, "memory": -1, "io": -1 })
    property var load: []

    function _keep(list: var, value: real): void {
        list.push(value)
        if (list.length > historyLength)
            list.splice(0, list.length - historyLength)
    }
    property var cpuCores: []
    property int coreCount: 0

    property int ramUsedPercent: 0
    property int swapUsedPercent: 0
    property int ramTotalMiB: 0
    property int ramUsedMiB: 0
    property int ramFreeMiB: 0
    property int ramAvailableMiB: 0
    property int ramCachedMiB: 0
    property int ramBuffersMiB: 0
    property int swapTotalMiB: 0
    property int swapUsedMiB: 0
    property int swapFreeMiB: 0

    // The shell's service lifecycle: derived from what the attachment and the unit say, so initialize() has
    // nothing to start.
    readonly property bool ready: _cpuSeen && _memorySeen
    readonly property bool loading: !ready && error === ""
    property string error: ""

    function initialize(): void {}

    // Readings come once a second: past a few seconds without one, what is shown has stopped. Counted from
    // the last reading, or from the shell's start while none came.
    readonly property int staleAfter: 5
    readonly property bool stale: staleSeconds >= staleAfter
    readonly property int staleSeconds: Math.max(0, Math.floor((_now - (_lastAt > 0 ? _lastAt : _since)) / 1000))
    property real _since: Date.now()
    property real _lastAt: 0
    property real _now: Date.now()

    Timer {
        interval: 1000
        repeat: true
        running: true
        onTriggered: root._now = Date.now()
    }

    property bool _cpuSeen: false
    property bool _memorySeen: false
    // Per stream: frames held until the snapshot answers (null once joined), and the last sequence applied.
    readonly property var _streams: ({ "hw.cpu": "cpu", "hw.memory": "memory", "hw.pressure": "pressure" })
    property var _held: ({ "hw.cpu": [], "hw.memory": [], "hw.pressure": [] })
    property var _applied: ({})
    property bool _joining: false

    function _join(): void {
        if (_joining || !Yoke.attached || !cpu.open || !memory.open || !pressureDelivery.open)
            return;
        _joining = true;
        _held = { "hw.cpu": [], "hw.memory": [], "hw.pressure": [] };
        _applied = {};
        for (const stream in _streams)
            Yoke.link.startStream(unit, stream, null,
                                  refusal => console.warn("stats: " + stream + " not started: " + refusal.code));
        Yoke.link.ask(unit, "hw.snapshot", "", answer => {
            error = "";
            const present = Yoke.json(answer);
            for (const stream in _streams) {
                const value = present ? present[_streams[stream]] : null;
                const at = value && value.sequence !== undefined ? value.sequence : 0;
                if (value)
                    _show(stream, value);
                _applied[stream] = at;
                const kept = _held[stream].filter(v => v.sequence > at);
                _held[stream] = null;
                for (const v of kept)
                    _apply(stream, v);
            }
        }, refusal => {
            console.warn("stats: hw.snapshot refused: " + refusal.code);
            error = "hw-monitor refused its snapshot: " + refusal.code;
            _joining = false;
        });
    }

    function _arrived(stream: string, frame: var): void {
        const value = Yoke.json(frame.payload);
        if (!value)
            return;
        if (_held[stream] !== null)
            _held[stream].push(value);
        else
            _apply(stream, value);
    }

    function _apply(stream: string, value: var): void {
        const last = _applied[stream];
        if (last !== undefined && value.sequence <= last)
            return;
        _applied[stream] = value.sequence;
        _show(stream, value);
    }

    function _show(stream: string, v: var): void {
        const mib = bytes => Math.round(bytes / 1048576);
        _lastAt = Date.now();
        _now = _lastAt;
        if (stream === "hw.cpu") {
            cpuTotal = Math.round(v.aggregate_usage_percent);
            const cores = v.cores.slice().sort((a, b) => a.core_index - b.core_index).map(c => Math.round(c.usage_percent));
            cpuCores = cores;
            coreCount = cores.length;
            const sorted = v.cores.slice().sort((a, b) => a.core_index - b.core_index);
            const freqs = sorted.map(c => c.frequency_mhz ?? 0);
            cpuFrequencies = freqs;
            cpuFrequencyMHz = freqs.length > 0 ? Math.round(freqs.reduce((a, b) => a + b, 0) / freqs.length) : 0;
            _keep(cpuHistory, v.aggregate_usage_percent);
            if (coreHistory.length !== sorted.length)
                coreHistory = sorted.map(() => []);
            sorted.forEach((c, i) => _keep(coreHistory[i], c.usage_percent));
            _cpuSeen = true;
            sampled();
        } else if (stream === "hw.pressure") {
            const share = psi => psi && psi.available && psi.some_avg10 !== null && psi.some_avg10 !== undefined ? psi.some_avg10 : -1;
            pressure = { "cpu": share(v.cpu), "memory": share(v.memory), "io": share(v.io) };
            load = v.load ?? [];
            for (const k of ["cpu", "memory", "io"])
                _keep(pressureHistory[k], Math.max(0, pressure[k]));
        } else {
            ramTotalMiB = mib(v.total_bytes);
            ramUsedMiB = mib(v.used_bytes);
            ramFreeMiB = mib(v.free_bytes);
            ramAvailableMiB = mib(v.available_bytes);
            ramBuffersMiB = mib(v.buffers_bytes);
            ramCachedMiB = mib(v.cached_bytes + v.buffers_bytes);
            ramUsedPercent = Math.round(v.usage_percent);
            swapTotalMiB = mib(v.swap_total_bytes);
            swapUsedMiB = mib(v.swap_used_bytes);
            swapFreeMiB = mib(v.swap_free_bytes);
            swapUsedPercent = v.swap_total_bytes > 0 ? Math.round(v.swap_used_bytes / v.swap_total_bytes * 100) : 0;
            _keep(ramHistory, v.usage_percent);
            _keep(swapHistory, v.swap_total_bytes > 0 ? 100 * v.swap_used_bytes / v.swap_total_bytes : 0);
            _memorySeen = true;
        }
    }

    Connections {
        target: Yoke
        function onAttachedChanged(): void {
            root._joining = false;
            root._join();
        }
        // The deliveries opened on the incarnation before are not ended by the Core, and nothing more
        // comes through them: they are opened again, and each, once open, joins again.
        function onUnitRestarted(unit: string): void {
            if (unit !== root.unit)
                return;
            root._joining = false;
            for (const d of [cpu, memory, pressureDelivery]) {
                d.active = false;
                d.active = true;
            }
        }
    }

    // A delivery that ended — the unit restarted, or crashed — is not opened again by itself: it is, every
    // second while the attachment holds, until the unit takes it; opened, it joins again.
    function _ended(): void {
        _joining = false;
        reopen.restart();
    }

    Timer {
        id: reopen
        interval: 1000
        onTriggered: {
            if (!Yoke.attached)
                return;
            for (const d of [cpu, memory, pressureDelivery]) {
                if (d.open)
                    continue;
                d.active = false;
                d.active = true;
            }
        }
    }

    Delivery {
        id: cpu

        attachment: Yoke.link
        unit: root.unit
        stream: "hw.cpu"
        onOpenChanged: root._join()
        onEnded: root._ended()
        onFrame: frame => root._arrived("hw.cpu", frame)
    }

    Delivery {
        id: memory

        attachment: Yoke.link
        unit: root.unit
        stream: "hw.memory"
        onOpenChanged: root._join()
        onEnded: root._ended()
        onFrame: frame => root._arrived("hw.memory", frame)
    }

    Delivery {
        id: pressureDelivery

        attachment: Yoke.link
        unit: root.unit
        stream: "hw.pressure"
        onOpenChanged: root._join()
        onEnded: root._ended()
        onFrame: frame => root._arrived("hw.pressure", frame)
    }
}
