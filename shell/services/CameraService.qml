pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Yoke.Interface

// The camera, from the unit camera of the shell's application (the Plugin com.yoke.video-simple, over
// V4L2): its pictures, while something wants to see them. The Plugin opens the camera when the stream
// starts and closes it when it stops: the camera — and its light — is on only while `wanted`.
//
//   wanted   — something shows the camera
//   format   — {format, width, height, fps, source}
//   picture  — the last picture, as a data: URL a QML Image shows; "" before the first
//   fps      — the pictures that arrived in the last second
//   live     — a picture arrived in the last two seconds
//   problem  — why there is no picture: the unit's own word, or that none comes
//
// Nothing here opens the camera.
Singleton {
    id: root

    readonly property string unit: "camera"

    property bool wanted: false
    property var format: null
    property string picture: ""
    property int fps: 0
    property bool live: false
    property string problem: ""

    property int _count: 0
    property real _shown: 0
    property bool _started: false

    function _start(): void {
        if (root._started || !root.wanted || !Yoke.attached || !delivery.open)
            return
        root._started = true
        root.problem = ""
        Yoke.link.startStream(root.unit, "video.frames", null, refusal => {
            root._started = false
            root.problem = refusal.message || refusal.code
        })
        Yoke.link.ask(root.unit, "video.format", "{}", answer => root.format = Yoke.json(answer), refusal => {})
        silence.restart()
    }

    function _stop(): void {
        if (!root._started)
            return
        root._started = false
        Yoke.link.stopStream(root.unit, "video.frames", () => {}, () => {})
        root.live = false
        root.fps = 0
        root.picture = ""
        silence.stop()
    }

    onWantedChanged: Qt.callLater(() => root.wanted ? root._start() : root._stop())

    Connections {
        target: Yoke
        function onAttachedChanged(): void {
            root._started = false
            root._start()
        }
        function onUnitRestarted(unit: string): void {
            if (unit !== root.unit)
                return
            root._started = false
            root._start()
        }
    }

    // The unit's word on itself: a camera it cannot open says so as its health.
    Connections {
        target: Yoke.link
        function onReceived(e: var): void {
            if (e.type !== "unit.condition.changed" || e.subject?.identity !== root.unit)
                return
            const c = e.condition ?? e
            if ((c.severity ?? 0) >= 50 && root.wanted)
                root.problem = c.line ?? c.message ?? ""
        }
    }

    // No picture for three seconds: the camera says nothing.
    Timer {
        id: silence
        interval: 3000
        onTriggered: {
            root.live = false
            if (root.wanted && root.problem === "")
                root.problem = Translation.tr("The camera gives no picture: another program may be using it")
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

    // A JPEG's bytes as base64: what a data: URL carries.
    readonly property string _alphabet: "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
    function _base64(buffer): string {
        const b = new Uint8Array(buffer)
        const a = root._alphabet
        const out = []
        let i = 0
        for (; i + 2 < b.length; i += 3) {
            const n = (b[i] << 16) | (b[i + 1] << 8) | b[i + 2]
            out.push(a[n >> 18] + a[(n >> 12) & 63] + a[(n >> 6) & 63] + a[n & 63])
        }
        if (i < b.length) {
            const n = (b[i] << 16) | ((i + 1 < b.length ? b[i + 1] : 0) << 8)
            out.push(a[n >> 18] + a[(n >> 12) & 63] + (i + 1 < b.length ? a[(n >> 6) & 63] : "=") + "=")
        }
        return out.join("")
    }

    Delivery {
        id: delivery
        attachment: Yoke.link
        unit: root.unit
        stream: "video.frames"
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
            root.picture = "data:image/jpeg;base64," + root._base64(frame.payload)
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
