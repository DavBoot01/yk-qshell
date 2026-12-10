pragma ComponentBehavior: Bound

import QtQuick

import qs.themes
import qs.services

// HistoryChart — a battery's charge (or rate) over a span, as UPower kept it: a line over a soft fill,
// coloured where the battery charged, with the span's start and now under it.
//
// Props: points ([{at, value, state}], oldest first), max (100 for the charge), unit ("%" or " W")
Item {
    id: root

    property var points: []
    property real max: 100
    property string unit: "%"

    implicitHeight: 96

    onPointsChanged: canvas.requestPaint()
    onWidthChanged: canvas.requestPaint()

    readonly property real _top: {
        if (root.max > 0)
            return root.max
        let m = 1
        for (const p of root.points)
            m = Math.max(m, p.value)
        return Math.ceil(m * 1.15)
    }

    Canvas {
        id: canvas
        anchors { left: parent.left; right: parent.right; top: parent.top; bottom: axis.top; bottomMargin: 2 }
        onPaint: {
            const ctx = getContext("2d")
            ctx.reset()
            const pts = root.points
            // Grid: a quarter at a time.
            ctx.strokeStyle = Qt.rgba(Theme.widget.textColorDim.r, Theme.widget.textColorDim.g, Theme.widget.textColorDim.b, 0.18)
            ctx.lineWidth = 1
            for (let q = 1; q < 4; q++) {
                const y = Math.round(height * q / 4) + 0.5
                ctx.beginPath(); ctx.moveTo(0, y); ctx.lineTo(width, y); ctx.stroke()
            }
            if (pts.length < 2)
                return
            const t0 = pts[0].at, t1 = pts[pts.length - 1].at
            const span = Math.max(1, t1 - t0)
            const x = p => (p.at - t0) / span * width
            const y = p => height - Math.max(0, Math.min(1, p.value / root._top)) * (height - 2) - 1
            // The fill under the line.
            const primary = Theme.colors.primary
            ctx.beginPath()
            ctx.moveTo(x(pts[0]), height)
            for (const p of pts)
                ctx.lineTo(x(p), y(p))
            ctx.lineTo(x(pts[pts.length - 1]), height)
            ctx.closePath()
            ctx.fillStyle = Qt.rgba(primary.r, primary.g, primary.b, 0.15)
            ctx.fill()
            // The line, segment by segment: charging in the highlight, the rest in the text's colour.
            ctx.lineWidth = 2
            for (let i = 1; i < pts.length; i++) {
                const charging = pts[i].state === "charging" || pts[i].state === "fully-charged"
                ctx.strokeStyle = charging ? primary : Theme.widget.textColor
                ctx.beginPath()
                ctx.moveTo(x(pts[i - 1]), y(pts[i - 1]))
                ctx.lineTo(x(pts[i]), y(pts[i]))
                ctx.stroke()
            }
        }
    }

    Item {
        id: axis
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
        height: 14
        Text {
            anchors.left: parent.left
            text: root.points.length > 0 ? Qt.formatTime(new Date(root.points[0].at), "hh:mm") : ""
            color: Theme.widget.textColorDim
            font.family: Theme.widget.fontFamily
            font.pixelSize: Theme.widget.fontSizeSmall - 1
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.points.length > 0 ? Translation.tr("top") + " " + Math.round(root._top) + root.unit : ""
            color: Theme.widget.textColorDim
            font.family: Theme.widget.fontFamily
            font.pixelSize: Theme.widget.fontSizeSmall - 1
        }
        Text {
            anchors.right: parent.right
            text: root.points.length > 0 ? Translation.tr("now") : ""
            color: Theme.widget.textColorDim
            font.family: Theme.widget.fontFamily
            font.pixelSize: Theme.widget.fontSizeSmall - 1
        }
    }
}
