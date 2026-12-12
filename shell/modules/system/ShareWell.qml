pragma ComponentBehavior: Bound

import QtQuick

import qs.themes
import qs.widgets

// ShareWell — a share over the last minute as glass has it (Theme.glass), a card sunk into the panel (Well):
// its label, its share now, its graph from 0 to 100 %, and a line below (SystemWells: the memory, the swap).
Well {
    id: root

    property string label: ""
    property int percent: 0
    // [0–100], the oldest first, and the count of readings that changes when it does.
    property var history: []
    property int revision: 0
    property color ink: Theme.colors.primary
    property string detail: ""

    height: 150

    Text {
        x: 16; y: 18
        text: root.label.toUpperCase()
        color: Theme.widget.textColorDim
        font.family: Theme.glass.sans
        font.pixelSize: Theme.widget.fontSizeSmall + 1
        font.weight: Font.DemiBold
        font.letterSpacing: 0.8
    }
    Text {
        anchors.right: parent.right
        anchors.rightMargin: 16
        y: 12
        text: root.percent + "%"
        color: root.ink
        font.family: Theme.glass.mono
        font.pixelSize: 20
        font.bold: true
    }
    HistoryGraph {
        x: 14
        y: 48
        width: parent.width - 28
        height: 56
        values: root.history
        span: 60
        revision: root.revision
        max: 100
        color: root.ink
        grid: false
        fillAlpha: 0.10
        lineWidth: 2
    }
    Text {
        x: 16
        width: parent.width - 32
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 14
        text: root.detail
        color: Theme.widget.textColorDim
        font.family: Theme.glass.mono
        font.pixelSize: Theme.widget.fontSizeSmall + 1
        elide: Text.ElideRight
    }
}
