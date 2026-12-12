import QtQuick

import qs.themes

// HistoryGraph — a figure over time, as btop draws it: an area filled from the bottom, the newest reading
// at the right edge, coloured by height — green low, yellow past the middle, red near the top — or in one
// colour. Faint lines mark the quarters.
//
// Props: values (an array, the oldest first; read, never copied), span (the readings across the width),
//        max (the top), color (one colour; unset, the gradient), grid, revision (bump it to repaint),
//        fillAlpha (how opaque the area is; 0, the line alone), lineWidth,
//        meter (as glass has it, Theme.glass: the meter's gradient from the bottom up, meterFrom to
//        meterTo, the line with its glow; `meterFrom`, `meterTo`, `meterGlow` give others)
Canvas {
    id: g

    property var values: []
    property int span: 120
    property real max: 100
    property color color: "transparent"
    property bool grid: true
    property int revision: 0
    property real fillAlpha: 0.35
    property real lineWidth: 1.3
    property bool meter: false
    property color meterFrom: Theme.glass.meterFrom
    property color meterTo: Theme.glass.meterTo
    property color meterGlow: Theme.glass.meterGlow
    onMeterFromChanged: requestPaint()
    onMeterToChanged: requestPaint()

    onRevisionChanged: requestPaint()
    onSpanChanged: requestPaint()
    onMaxChanged: requestPaint()
    onValuesChanged: requestPaint()
    onWidthChanged: requestPaint()
    onHeightChanged: requestPaint()

    function _fill(ctx: var, alpha: real): var {
        if (g.meter) {
            const m = ctx.createLinearGradient(0, g.height, 0, 0)
            const from = g.meterFrom, to = g.meterTo
            m.addColorStop(0, Qt.rgba(from.r, from.g, from.b, alpha))
            m.addColorStop(1, Qt.rgba(to.r, to.g, to.b, alpha))
            return m
        }
        if (g.color.a > 0)
            return Qt.rgba(g.color.r, g.color.g, g.color.b, alpha)
        const grad = ctx.createLinearGradient(0, g.height, 0, 0)
        const c = (col, a) => Qt.rgba(col.r, col.g, col.b, a)
        grad.addColorStop(0, c(Theme.widget.colorOk, alpha))
        grad.addColorStop(0.55, c(Theme.widget.colorWarn, alpha))
        grad.addColorStop(1, c(Theme.widget.colorCritical, alpha))
        return grad
    }

    onPaint: {
        const ctx = getContext("2d")
        ctx.reset()
        const w = g.width, h = g.height
        if (w <= 0 || h <= 0)
            return
        if (g.grid) {
            ctx.strokeStyle = Qt.rgba(Theme.widget.textColorDim.r, Theme.widget.textColorDim.g, Theme.widget.textColorDim.b, 0.12)
            ctx.lineWidth = 1
            ctx.beginPath()
            for (const q of [0.25, 0.5, 0.75]) {
                const y = Math.round(h * q) + 0.5
                ctx.moveTo(0, y)
                ctx.lineTo(w, y)
            }
            ctx.stroke()
        }
        const v = g.values ?? []
        const n = v.length
        if (n < 2)
            return
        const first = Math.max(0, n - g.span)
        const step = w / Math.max(1, g.span - 1)
        const x = i => w - (n - 1 - i) * step
        const y = i => h - Math.max(0, Math.min(1, v[i] / g.max)) * (h - 1)
        ctx.beginPath()
        ctx.moveTo(x(first), h)
        for (let i = first; i < n; i++)
            ctx.lineTo(x(i), y(i))
        ctx.lineTo(x(n - 1), h)
        ctx.closePath()
        if (g.fillAlpha > 0) {
            ctx.fillStyle = g._fill(ctx, g.fillAlpha)
            ctx.fill()
        }
        ctx.beginPath()
        ctx.moveTo(x(first), y(first))
        for (let i = first + 1; i < n; i++)
            ctx.lineTo(x(i), y(i))
        ctx.strokeStyle = g._fill(ctx, 0.95)
        if (g.meter) {
            ctx.shadowColor = g.meterGlow
            ctx.shadowBlur = 8
        }
        ctx.lineWidth = g.lineWidth
        ctx.lineJoin = "round"
        ctx.stroke()
    }
}
