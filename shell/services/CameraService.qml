pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import Yoke.Interface

// The cameras, from the unit camera of the shell's application (the Plugin com.yoke.camera, over V4L2):
// which there are and the images each gives, the one captured, its controls, and its picture while
// something wants to see it. The Plugin opens the camera when the stream starts and closes it when it
// stops: the camera — and its light — is on only while `wanted`. Nothing here opens a camera.
//
// ── Properties ────────────────────────────────────────────────────────────────
//   wanted    — something shows the camera — want(true) and want(false), once each —: the preview flows
//   status    — {camera: {device, name, format, width, height, fps, preview_fps, source}, flowing, problem}
//   camera    — status.camera
//   devices   — [{device, name, current, formats: [{format, description, supported, sizes: [{width, height, fps: []}]}]}]
//   controls  — the captured camera's, [{id, key, name, group, type, value, default, min, max, step, items, inactive, read_only}]
//   picture   — the last preview, a data: URL a QML Image shows; "" before the first
//   fps       — the previews that arrived in the last second
//   live      — a preview arrived in the last two seconds
//   problem   — why there is no picture
//   busy, lastError, lastDone
//
// ── Functions ─────────────────────────────────────────────────────────────────
//   readDevices(), readControls(), select(device, format, width, height, fps), set(key, value), reset()
//
// ── Profiles ──────────────────────────────────────────────────────────────────
//   profiles  — the profiles of the camera captured: [{name, camera, controls: {key: value}, atLogin}]
//   saveProfile(name), applyProfile(name), removeProfile(name), setAtLogin(name, on), inUse(profile)
//
// A camera keeps its controls while it is powered, whoever opens it after — a call in Teams sees them —, and
// loses them when it is unplugged or the host restarts. A profile is a camera's controls, saved by the
// camera's name: applied with one click, and, where it is marked so, at every start of the unit, to every
// camera plugged in that it is for.
//
// ── Stills and recordings ─────────────────────────────────────────────────────
//   photoDelay, recordDelay — seconds counted down before; encoder ("auto", "vaapi", "nvenc", "x264");
//   audio ("" none, "default", or a source's name); photosDir, videosDir: all kept
//   encoders  — [{id, name, available}], what the Plugin found works
//   countdown, countdownFor ("photo" | "record"), recording (the Plugin's, or null), recordSeconds
//   photo(), startRecording(), stopRecording(), cancelCountdown(), setOption(key, value), openFolder(kind)
//   signal saved(kind, path), signal failed(kind, line)
//
// The Plugin takes them: the camera can be read by one program at once, and it is the one reading it. A
// still is the camera's own picture at the size chosen; a recording is H.264 in an MP4, with the sound of a
// source if one is chosen. A recording goes on with the bubble and the panel closed: the camera stays on
// until it is stopped.
//
// The camera chosen — device, format, size, rate —, the profiles and the options above are kept in
// ~/.local/state/yk-qshell/camera.json; the camera chosen is chosen again whenever the unit starts.
Singleton {
    id: root

    readonly property string unit: "camera"

    function initialize(): void {}

    // Who shows the picture — the panel, the bubble —: the preview flows while one does.
    property int _wanters: 0
    readonly property bool wanted: root._wanters > 0
    function want(on: bool): void { root._wanters = Math.max(0, root._wanters + (on ? 1 : -1)) }

    property var status: null
    readonly property var camera: root.status ? root.status.camera : null
    property var devices: []
    property var controls: []
    property string picture: ""
    property int fps: 0
    property bool live: false
    property string problem: ""
    property string busy: ""
    property string lastError: ""
    property string lastDone: ""

    // ── Questions ─────────────────────────────────────────────────────────────
    function readStatus(): void {
        Yoke.link.ask(root.unit, "camera.status", "{}", answer => {
            const v = Yoke.json(answer)
            if (!v)
                return
            root.status = v
            if (v.problem && root.wanted)
                root.problem = v.problem
            root._chooseKept()
            root._applyAtStart()
        }, refusal => root.problem = refusal.message || refusal.code)
    }

    function readDevices(): void {
        Yoke.link.ask(root.unit, "camera.devices", "{}", answer => {
            const v = Yoke.json(answer)
            if (v)
                root.devices = v.devices ?? []
        }, refusal => root.lastError = refusal.message || refusal.code)
    }

    function readControls(): void {
        Yoke.link.ask(root.unit, "camera.controls", "{}", answer => {
            const v = Yoke.json(answer)
            if (v)
                root.controls = v.controls ?? []
        }, refusal => root.lastError = refusal.message || refusal.code)
    }

    // ── Commands ──────────────────────────────────────────────────────────────
    function select(device: string, format: string, width: int, height: int, fps: real): void {
        root._command("camera.select", { "device": device, "format": format, "width": width, "height": height, "fps": fps }, "select", () => {
            kept.device = device
            kept.format = format
            kept.width = width
            kept.height = height
            kept.fps = fps
            root.picture = ""
            root.readStatus()
            root.readDevices()
            root.readControls()
        })
    }

    // Another camera, as it was captured — its format and size where it gives them —, else MJPEG at the
    // largest size up to 1280×720, at its fastest rate.
    function selectDevice(d: var): void {
        const cam = root.camera
        const formats = d.formats.filter(f => f.supported)
        if (formats.length === 0)
            return
        const f = formats.find(x => cam && x.format === cam.format) ?? formats.find(x => x.format === "mjpeg") ?? formats[0]
        const s = f.sizes.find(x => cam && x.width === cam.width && x.height === cam.height)
            ?? f.sizes.find(x => x.width * x.height <= 1280 * 720) ?? f.sizes[f.sizes.length - 1]
        root.select(d.device, f.format, s.width, s.height, s.fps[0] ?? 30)
    }

    function set(key: string, value: var): void {
        root._command("camera.control.set", { "control": key, "value": value }, key, () => root.readControls())
    }

    function reset(): void {
        root._command("camera.control.reset", {}, "reset", () => root.readControls())
    }

    function _command(type: string, payload: var, on: string, then: var): void {
        root.lastError = ""
        root.busy = on
        Yoke.link.command(root.unit, type, JSON.stringify(payload), ack => {
            if (ack.outcome === "OUTCOME_ACCEPTED")
                return
            root.busy = ""
            if (ack.outcome === "OUTCOME_FAILED") {
                root.lastError = ack.line
                root.readControls()
            } else {
                root.lastDone = ack.line
                then()
            }
        }, refusal => {
            root.busy = ""
            root.lastError = refusal.message || refusal.code
        })
    }

    // ── Profiles ──────────────────────────────────────────────────────────────
    readonly property var _allProfiles: kept.profiles ? Array.from(kept.profiles) : []
    readonly property var profiles: root.camera ? root._allProfiles.filter(p => p.camera === root.camera.name) : []

    // The controls a profile holds: every one a person sets, the inactive ones too, so that a profile with
    // a manual exposure holds its exposure time.
    function _snapshot(): var {
        const out = {}
        for (const c of root.controls)
            if (!c.read_only && c.type !== "button" && c.value !== undefined)
                out[c.key] = c.value
        return out
    }

    // The controls are read again from the camera first: another program — cameractrls, a call — may have
    // changed them since the panel read them.
    function saveProfile(name: string): void {
        const n = name.trim()
        if (n === "" || !root.camera)
            return
        const cam = root.camera.name
        Yoke.link.ask(root.unit, "camera.controls", "{}", answer => {
            const v = Yoke.json(answer)
            if (v)
                root.controls = v.controls ?? []
            const was = root._allProfiles.find(p => p.camera === cam && p.name === n)
            const profile = { "name": n, "camera": cam, "controls": root._snapshot(), "atLogin": was ? !!was.atLogin : false }
            kept.profiles = root._allProfiles.filter(p => p !== was).concat([profile])
        }, refusal => root.lastError = refusal.message || refusal.code)
    }

    function applyProfile(name: string): void {
        const p = root.profiles.find(x => x.name === name)
        if (p)
            root._command("camera.controls.apply", { "controls": p.controls }, "profile:" + name, () => root.readControls())
    }

    function removeProfile(name: string): void {
        if (!root.camera)
            return
        kept.profiles = root._allProfiles.filter(p => !(p.camera === root.camera.name && p.name === name))
    }

    // One profile a camera at most is applied at the start: marking one unmarks the others of that camera.
    function setAtLogin(name: string, on: bool): void {
        if (!root.camera)
            return
        const cam = root.camera.name
        kept.profiles = root._allProfiles.map(p => p.camera !== cam ? p : Object.assign({}, p, { "atLogin": on && p.name === name }))
    }

    // The profile is what the camera holds now: every control it saved has its value, but those the camera
    // sets itself.
    function inUse(p: var): bool {
        if (!p || root.controls.length === 0)
            return false
        return Object.keys(p.controls).every(k => {
            const c = root.controls.find(x => x.key === k)
            return !c || c.inactive || c.value === p.controls[k]
        })
    }

    // At a start of the unit: every camera plugged in with a profile marked for it is given it.
    property bool _appliedAtStart: false
    function _applyAtStart(): void {
        if (root._appliedAtStart)
            return
        const marked = root._allProfiles.filter(p => p.atLogin)
        if (marked.length === 0)
            return
        root._appliedAtStart = true
        Yoke.link.ask(root.unit, "camera.devices", "{}", answer => {
            const v = Yoke.json(answer)
            for (const d of (v ? v.devices ?? [] : [])) {
                const p = marked.find(x => x.camera === d.name)
                if (p)
                    Yoke.link.command(root.unit, "camera.controls.apply", JSON.stringify({ "device": d.device, "controls": p.controls }),
                                      ack => { if (ack.outcome !== "OUTCOME_ACCEPTED") console.info("camera: " + p.name + " on " + d.name + ": " + ack.line) },
                                      refusal => {})
            }
        }, refusal => root._appliedAtStart = false)
    }

    // ── Stills and recordings ─────────────────────────────────────────────────
    signal saved(string kind, string path)
    signal failed(string kind, string line)

    property var encoders: []
    property int countdown: 0
    property string countdownFor: ""
    readonly property var recording: root.status ? root.status.recording ?? null : null
    property bool _recordingAsked: false
    readonly property bool recordingNow: root.recording !== null || root._recordingAsked
    property real _recordSince: 0
    property int recordSeconds: 0
    property bool taking: false

    readonly property int photoDelay: kept.photoDelay
    readonly property int recordDelay: kept.recordDelay
    readonly property string encoder: kept.encoder || "auto"
    readonly property string audio: kept.audio
    readonly property string photosDir: kept.photosDir || root._pictures + "/Camera"
    readonly property string videosDir: kept.videosDir || root._videos + "/Camera"

    function setOption(key: string, value: var): void { kept[key] = value }

    function readEncoders(): void {
        if (root.encoders.length > 0)
            return
        Yoke.link.ask(root.unit, "camera.encoders", "{}", answer => {
            const v = Yoke.json(answer)
            if (v)
                root.encoders = v.encoders ?? []
        }, refusal => {})
    }

    function _stamp(): string { return Qt.formatDateTime(new Date(), "yyyyMMdd_HHmmss") }

    function photo(): void {
        if (root.countdown > 0 || root.taking)
            return
        root._count_down("photo", root.photoDelay)
    }

    function startRecording(): void {
        if (root.countdown > 0 || root.recordingNow)
            return
        root._count_down("record", root.recordDelay)
    }

    function cancelCountdown(): void {
        ticker.stop()
        root.countdown = 0
        root.countdownFor = ""
    }

    function _count_down(what: string, seconds: int): void {
        root.countdownFor = what
        if (seconds <= 0) {
            root._go()
            return
        }
        root.countdown = seconds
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
                root._go()
            }
        }
    }

    function _go(): void {
        const what = root.countdownFor
        root.countdownFor = ""
        root.countdown = 0
        if (what === "photo")
            root._takePhoto()
        else if (what === "record")
            root._record()
    }

    function _takePhoto(): void {
        const path = root.photosDir + "/IMG_" + root._stamp() + ".jpg"
        root.taking = true
        Yoke.link.command(root.unit, "camera.photo", JSON.stringify({ "path": path }), ack => {
            if (ack.outcome === "OUTCOME_ACCEPTED")
                return
            root.taking = false
            if (ack.outcome === "OUTCOME_DONE")
                root.saved("photo", path)
            else
                root.failed("photo", ack.line)
        }, refusal => {
            root.taking = false
            root.failed("photo", refusal.message || refusal.code)
        })
    }

    function _record(): void {
        const path = root.videosDir + "/VID_" + root._stamp() + ".mp4"
        const audio = root.audio === "default" ? "default" : root.audio
        root._recordingAsked = true
        Yoke.link.command(root.unit, "camera.record.start", JSON.stringify({ "path": path, "encoder": root.encoder, "audio": audio }), ack => {
            if (ack.outcome === "OUTCOME_ACCEPTED")
                return
            if (ack.outcome === "OUTCOME_DONE") {
                root._recordSince = Date.now()
                root.recordSeconds = 0
                root._recordPath = path
                root.readStatus()
            } else {
                root._recordingAsked = false
                root.failed("record", ack.line)
            }
        }, refusal => {
            root._recordingAsked = false
            root.failed("record", refusal.message || refusal.code)
        })
    }

    property string _recordPath: ""
    property bool stopping: false

    function stopRecording(): void {
        if (root.stopping)
            return
        root.stopping = true
        Yoke.link.command(root.unit, "camera.record.stop", "{}", ack => {
            if (ack.outcome === "OUTCOME_ACCEPTED")
                return
            root.stopping = false
            root._recordingAsked = false
            if (ack.outcome === "OUTCOME_DONE")
                root.saved("video", root._recordPath)
            else
                root.failed("record", ack.line)
            root.readStatus()
        }, refusal => {
            root.stopping = false
            root.failed("record", refusal.message || refusal.code)
        })
    }

    // While a recording is made: its time, and the Plugin asked every two seconds whether it still is —
    // ffmpeg may stop on its own, a disk full, a camera unplugged.
    Timer {
        interval: 500
        repeat: true
        running: root.recordingNow && root._recordSince > 0
        onTriggered: root.recordSeconds = Math.floor((Date.now() - root._recordSince) / 1000)
    }
    Timer {
        interval: 2000
        repeat: true
        running: root.recordingNow && !root.stopping
        onTriggered: {
            Yoke.link.ask(root.unit, "camera.status", "{}", answer => {
                const v = Yoke.json(answer)
                if (!v)
                    return
                root.status = v
                if (!v.recording && root._recordingAsked && root._recordSince > 0 && !root.stopping) {
                    root._recordingAsked = false
                    root._recordSince = 0
                    root.failed("record", v.record_error || Translation.tr("The recording stopped"))
                }
            }, refusal => {})
        }
    }
    onRecordingNowChanged: if (!root.recordingNow) root._recordSince = 0

    function openFolder(kind: string): void {
        const dir = kind === "video" ? root.videosDir : root.photosDir
        Quickshell.execDetached(["sh", "-c", "mkdir -p \"$1\" && xdg-open \"$1\"", "sh", dir])
    }
    function openFile(path: string): void { Quickshell.execDetached(["xdg-open", path]) }

    // Where XDG puts pictures and videos, in the person's language.
    property string _pictures: Quickshell.env("HOME") + "/Pictures"
    property string _videos: Quickshell.env("HOME") + "/Videos"
    Process {
        running: true
        command: ["sh", "-c", "xdg-user-dir PICTURES; xdg-user-dir VIDEOS"]
        stdout: StdioCollector {
            onStreamFinished: {
                const l = text.trim().split("\n")
                if (l[0]) root._pictures = l[0]
                if (l[1]) root._videos = l[1]
            }
        }
    }

    // ── The camera chosen, kept ───────────────────────────────────────────────
    readonly property string _stateDir:
        (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/yk-qshell"

    // The unit chose by its arguments: the camera kept is chosen again, once a unit's incarnation, where
    // it is not what the unit captures.
    property bool _chosen: false
    function _chooseKept(): void {
        const c = root.camera
        if (root._chosen || !c || !kept.device || c.source !== "camera")
            return
        root._chosen = true
        if (c.device === kept.device && c.format === kept.format && c.width === kept.width && c.height === kept.height && c.fps === kept.fps)
            return
        Yoke.link.command(root.unit, "camera.select", JSON.stringify({ "device": kept.device, "format": kept.format,
                          "width": kept.width, "height": kept.height, "fps": kept.fps }), ack => {
            if (ack.outcome === "OUTCOME_DONE")
                root.readStatus()
        }, refusal => {})
    }

    Process {
        id: mkdir
        command: ["mkdir", "-p", root._stateDir]
        running: true
    }

    FileView {
        id: store
        path: root._stateDir + "/camera.json"
        // Read again when it changes: another instance of the shell, or a hand, may write it.
        watchChanges: true
        onFileChanged: reload()
        onAdapterUpdated: writeAdapter()
        printErrors: false
        JsonAdapter {
            id: kept
            property string device: ""
            property string format: ""
            property int width: 0
            property int height: 0
            property real fps: 0
            property var profiles: []
            property int photoDelay: 0
            property int recordDelay: 3
            property string encoder: "auto"
            property string audio: "default"
            property string photosDir: ""
            property string videosDir: ""
        }
    }

    // ── The preview ───────────────────────────────────────────────────────────
    property int _count: 0
    property real _shown: 0
    property bool _started: false

    // A stop on its way: a start waits for the Core to say the stream stopped, so the two never cross.
    property bool _stopping: false

    function _start(): void {
        if (root._started || root._stopping || !root.wanted || !Yoke.attached || !delivery.open)
            return
        root._started = true
        root.problem = ""
        Yoke.link.startStream(root.unit, "camera.preview", null, refusal => {
            root._started = false
            root.problem = refusal.message || refusal.code
        })
        silence.restart()
    }

    function _stop(): void {
        root.live = false
        root.fps = 0
        root.picture = ""
        silence.stop()
        if (!root._started || root._stopping)
            return
        root._started = false
        root._stopping = true
        const stopped = () => {
            root._stopping = false
            root._settle()
        }
        Yoke.link.stopStream(root.unit, "camera.preview", stopped, stopped)
    }

    // Brings the stream to what is wanted, as it stands now: a flip and back in one turn changes nothing.
    function _settle(): void {
        if (root.wanted) {
            root.readStatus()
            root.readDevices()
            root.readControls()
            root.readEncoders()
            root._start()
        } else {
            root._stop()
        }
    }

    onWantedChanged: Qt.callLater(root._settle)

    Connections {
        target: Yoke
        function onAttachedChanged(): void {
            root._started = false
            root._stopping = false
            root._chosen = false
            if (Yoke.attached)
                root.readStatus()
            root._start()
        }
        function onUnitRestarted(unit: string): void {
            if (unit !== root.unit)
                return
            root._started = false
            root._chosen = false
            root._appliedAtStart = false
            root.readStatus()
            // The delivery opened on the incarnation before is left open but silent: it is opened again,
            // and starts the stream once open.
            delivery.active = false
            delivery.active = true
        }
    }

    // The unit's word on itself: a camera it cannot open says so as its health.
    Connections {
        target: Yoke.link
        function onReceived(e: var): void {
            if (e.type !== "unit.condition.changed" || e.subject?.identity !== root.unit)
                return
            if (root.wanted)
                root.readStatus()
        }
    }

    // No picture for three seconds: the camera says nothing. The stream is started again — a start lost
    // in a restart of the unit, a camera another program let go —, and again every three seconds while
    // the panel is open.
    Timer {
        id: silence
        interval: 3000
        onTriggered: {
            root.live = false
            if (root.wanted && root.problem === "")
                root.problem = Translation.tr("The camera gives no picture: another program may be using it")
            root.readStatus()
            if (root.wanted && root._started) {
                root._stop()
                silence.restart()
            }
        }
    }

    Timer {
        interval: 1000
        repeat: true
        running: root._started
        onTriggered: {
            root.fps = root._count
            root._count = 0
        }
    }

    Delivery {
        id: delivery
        attachment: Yoke.link
        unit: root.unit
        stream: "camera.preview"
        onOpenChanged: root._start()
        onEnded: {
            root._started = false
            reopen.restart()
        }
        onFrame: frame => {
            if (!root._started)
                return
            // A picture is shown at most every 60 ms: one that comes sooner goes, so pictures never queue
            // up behind their decoding.
            const now = Date.now()
            if (now - root._shown < 60)
                return
            root._shown = now
            root._count++
            root.live = true
            root.problem = ""
            silence.restart()
            root.picture = Yoke.link.text(frame.payload)
        }
    }

    Timer {
        id: reopen
        interval: 1000
        onTriggered: {
            if (!Yoke.attached || delivery.open)
                return
            delivery.active = false
            delivery.active = true
        }
    }
}
