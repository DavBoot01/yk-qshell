pragma ComponentBehavior: Bound

import QtQuick

import qs.themes
import qs.widgets

// RamRing — the memory in a line of the bar, as glass has it (Theme.glass): a ring of the share used, the
// share, and what is used of the whole.
//
// Bind from SystemStats:
//   usedPercent: SystemStats.ramUsedPercent
//   usedMiB:     SystemStats.ramUsedMiB
//   totalMiB:    SystemStats.ramTotalMiB
Row {
    id: root

    property int usedPercent: 0
    property int usedMiB:     0
    property int totalMiB:    0

    spacing: 8

    readonly property color _ink:
        root.usedPercent >= 90 ? Theme.widget.colorCritical :
        root.usedPercent >= 70 ? Theme.widget.colorWarn     :
                                 Theme.colors.primary

    Ring {
        anchors.verticalCenter: parent.verticalCenter
        fraction: root.usedPercent / 100
        color: root._ink
    }
    // A reading's text as wide as its widest, so the island keeps its width as the reading moves (the
    // islands beside it would give way and come back otherwise).
    TextMetrics {
        id: widestShare
        font.family: Theme.glass.mono
        font.pixelSize: Theme.widget.fontSize
        font.bold: true
        text: "100%"
    }
    // The amount used as wide as the whole.
    TextMetrics {
        id: widestAmount
        font.family: Theme.glass.mono
        font.pixelSize: Theme.widget.fontSizeSmall + 1
        text: (root.totalMiB / 1024).toFixed(1) + " / " + (root.totalMiB / 1024).toFixed(1) + " GiB"
    }
    Text {
        anchors.verticalCenter: parent.verticalCenter
        width: widestShare.advanceWidth
        text: root.usedPercent + "%"
        color: Theme.widget.textColor
        font.family: Theme.glass.mono
        font.pixelSize: Theme.widget.fontSize
        font.bold: true
    }
    Text {
        anchors.verticalCenter: parent.verticalCenter
        width: widestAmount.advanceWidth
        horizontalAlignment: Text.AlignRight
        text: (root.usedMiB / 1024).toFixed(1) + " / " + (root.totalMiB / 1024).toFixed(1) + " GiB"
        color: Theme.widget.textColorDim
        font.family: Theme.glass.mono
        font.pixelSize: Theme.widget.fontSizeSmall + 1
    }
}
