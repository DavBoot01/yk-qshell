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
    Text {
        anchors.verticalCenter: parent.verticalCenter
        text: root.usedPercent + "%"
        color: Theme.widget.textColor
        font.family: Theme.glass.mono
        font.pixelSize: Theme.widget.fontSize
        font.bold: true
    }
    Text {
        anchors.verticalCenter: parent.verticalCenter
        text: (root.usedMiB / 1024).toFixed(1) + " / " + (root.totalMiB / 1024).toFixed(1) + " GiB"
        color: Theme.widget.textColorDim
        font.family: Theme.glass.mono
        font.pixelSize: Theme.widget.fontSizeSmall + 1
    }
}
