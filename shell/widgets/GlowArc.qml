pragma ComponentBehavior: Bound

import QtQuick

import qs.themes

// GlowArc — a share as an arc on a track, as glass has it (Theme.glass): round ends, the fill a gradient
// across the arc from its left to its right (from `from` through `to`, and on to `hot` where it is given),
// so a short fill is the colour of where it ends, and a glow about it. The arc starts at `start` degrees
// (clockwise from three o'clock) and sweeps `sweep` degrees; the item is its square, the glow drawn past it.
//
//   GlowArc { width: 72; height: 72; value: 0.6; start: 135; sweep: 270 }
Item {
    id: root

    property real value: 0                  // [0–1], clamped
    property real start: -90
    property real sweep: 360
    property real thickness: 6
    property color from: Theme.glass.meterFrom
    property color to: Theme.glass.meterTo
    property color hot: "transparent"
    property color track: Theme.glass.meterTrack
    property bool glow: true
    // Whether a new value is reached in a short animation: each of its frames is the canvas painted again,
    // its glow blurred, on the GUI thread; off for a gauge read every second, as the bar's are.
    property bool animated: true

    readonly property real _value: Math.max(0, Math.min(1, root.value))
    // Room for the glow beyond the square.
    readonly property real _pad: root.glow ? 10 : 0

    implicitWidth: 72
    implicitHeight: 72

    property real _shown: root._value
    Behavior on _shown { enabled: root.animated; NumberAnimation { duration: Theme.animation.duration } }

    on_ShownChanged: canvas.requestPaint()
    onFromChanged: canvas.requestPaint()
    onToChanged: canvas.requestPaint()
    onHotChanged: canvas.requestPaint()
    onTrackChanged: canvas.requestPaint()
    onStartChanged: canvas.requestPaint()
    onSweepChanged: canvas.requestPaint()
    onThicknessChanged: canvas.requestPaint()

    Canvas {
        id: canvas
        anchors.fill: parent
        anchors.margins: -root._pad
        renderStrategy: Canvas.Cooperative
        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()

        onPaint: {
            const ctx = getContext("2d")
            ctx.reset()
            const cx = width / 2
            const cy = height / 2
            const r = Math.min(root.width, root.height) / 2 - root.thickness / 2
            if (r <= 0)
                return
            const a0 = root.start * Math.PI / 180
            const a1 = (root.start + root.sweep) * Math.PI / 180
            ctx.lineCap = "round"
            ctx.lineWidth = root.thickness

            ctx.strokeStyle = root.track
            ctx.beginPath()
            ctx.arc(cx, cy, r, a0, a1, false)
            ctx.stroke()

            if (root._shown <= 0)
                return
            const g = ctx.createLinearGradient(cx - r, cy, cx + r, cy)
            const hot = root.hot.a > 0
            g.addColorStop(0, root.from)
            g.addColorStop(hot ? 0.5 : 1, root.to)
            if (hot)
                g.addColorStop(1, root.hot)
            ctx.strokeStyle = g
            if (root.glow && Theme.glass.enabled) {
                ctx.shadowColor = Theme.glass.meterGlow
                ctx.shadowBlur = 12
            }
            ctx.beginPath()
            ctx.arc(cx, cy, r, a0, a0 + (a1 - a0) * root._shown, false)
            ctx.stroke()
        }
    }
}
