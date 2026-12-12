pragma ComponentBehavior: Bound

import QtQuick

import qs.themes
import qs.widgets

// CpuSparkline — the CPU in a line of the bar, as glass has it (Theme.glass): its glyph, its usage, and a
// line of its last half minute, scaled to the highest reading in it (never below 10 %).
//
// Bind from SystemStats, and bump `revision` at each reading (SystemStats.sampled):
//   totalPercent: SystemStats.cpuTotal
//   history:      SystemStats.cpuHistory
Row {
    id: root

    property int totalPercent: 0
    property var history: []
    property int revision: 0
    // The readings the line spans.
    property int span: 30

    spacing: 8

    readonly property color _valueColor:
        root.totalPercent >= 90 ? Theme.widget.colorCritical :
        root.totalPercent >= 70 ? Theme.widget.colorWarn     :
                                  Theme.widget.textColor

    Text {
        anchors.verticalCenter: parent.verticalCenter
        text: "󰻠"
        color: Theme.glass.cyan
        font.family: Theme.glass.mono
        font.pixelSize: 16
    }
    // A reading's text as wide as its widest, so the island keeps its width as the reading moves (the
    // islands beside it would give way and come back otherwise).
    TextMetrics {
        id: widest
        font.family: Theme.glass.mono
        font.pixelSize: Theme.widget.fontSize
        font.bold: true
        text: "100%"
    }
    Text {
        anchors.verticalCenter: parent.verticalCenter
        width: widest.advanceWidth
        text: root.totalPercent + "%"
        color: root._valueColor
        font.family: Theme.glass.mono
        font.pixelSize: Theme.widget.fontSize
        font.bold: true
    }
    HistoryGraph {
        anchors.verticalCenter: parent.verticalCenter
        width: 44
        height: 20
        values: root.history
        span: root.span
        revision: root.revision
        max: {
            void root.revision
            const v = root.history ?? []
            return Math.max(10, ...v.slice(-root.span)) * 1.15
        }
        color: Theme.glass.cyan
        grid: false
        fillAlpha: 0
        lineWidth: 1.6
    }
}
