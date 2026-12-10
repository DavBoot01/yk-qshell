pragma ComponentBehavior: Bound

import QtQuick

import qs.themes
import qs.modules.common

// TrendBox — a few figures over time in one frame, as btop draws the network: a title, each figure's
// colour, name and present value, and their graphs over one another, scaled to the highest reading shown
// (never below `floor`).
//
// Props: title, series ([{name, values, color, text}]: values the oldest first, read, never copied),
//        span (the readings across the width), revision (bump it to repaint), floor, faded
Item {
    id: box

    property string title
    property var series: []
    property int span: 60
    property int revision: 0
    property real floor: 1
    property bool faded: false

    // The highest reading in the span, of any figure: the top of the graphs.
    readonly property real ceiling: {
        void box.revision;
        let m = box.floor
        for (const s of box.series) {
            const v = s.values ?? []
            for (let i = Math.max(0, v.length - box.span); i < v.length; i++)
                if (v[i] > m)
                    m = v[i]
        }
        return m
    }

    Item {
        id: head
        anchors { top: parent.top; left: parent.left; right: parent.right }
        height: 18
        Text {
            id: name
            anchors { left: parent.left; verticalCenter: parent.verticalCenter }
            text: box.title
            color: Theme.widget.textColorDim
            font.family: Theme.widget.fontFamily
            font.pixelSize: Theme.widget.fontSizeSmall
            font.bold: true
        }
        Row {
            anchors { right: parent.right; verticalCenter: parent.verticalCenter }
            spacing: 10
            Repeater {
                model: box.series
                delegate: Row {
                    id: legend
                    required property var modelData
                    spacing: 4
                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        width: 7; height: 7; radius: 3.5
                        color: legend.modelData.color
                    }
                    DimText { text: legend.modelData.name + " " + legend.modelData.text }
                }
            }
        }
    }

    Rectangle {
        anchors { top: head.bottom; topMargin: 4; left: parent.left; right: parent.right; bottom: parent.bottom }
        radius: Theme.rounding.button
        color: Theme.widget.subtleBackground
        clip: true
        Repeater {
            model: box.series
            delegate: HistoryGraph {
                required property var modelData
                anchors { fill: parent; margins: 2 }
                opacity: box.faded ? 0.3 : 1
                values: modelData.values
                color: modelData.color
                span: box.span
                max: box.ceiling
                revision: box.revision
                grid: false
            }
        }
    }
}
