pragma ComponentBehavior: Bound

import QtQuick

import qs.themes
import qs.services
import qs.widgets

// SystemWells — the system page's readings as glass has it (Theme.glass), cards sunk into the panel (Well):
//   CPU      each core's load now, a bar apiece (the whole is the bar's gadget)
//   Memory   the share used over the last minute, and what of the whole
//   Swap     the same, where there is swap
Column {
    id: root

    spacing: 12

    // A reading came: the graphs are drawn again.
    property int _revision: 0
    Connections {
        target: SystemStats
        function onSampled(): void { root._revision++ }
    }

    // A load's colour: cyan, then the warning and critical colours.
    function _ink(percent: real): color {
        return percent >= 90 ? Theme.widget.colorCritical
             : percent >= 70 ? Theme.widget.colorWarn : Theme.glass.cyan
    }

    // A card's label, as the design's: small, bold, spaced; its words in capitals (`words`), what follows
    // them (`after`) as it is.
    component Label: Text {
        property string words: ""
        property string after: ""
        text: words.toUpperCase() + after
        color: Theme.widget.textColorDim
        font.family: Theme.glass.sans
        font.pixelSize: Theme.widget.fontSizeSmall + 1
        font.weight: Font.DemiBold
        font.letterSpacing: 0.8
    }
    // ── CPU: each core ────────────────────────────────────────────────────────
    Well {
        width: parent.width
        height: 150
        opacity: SystemStats.stale ? 0.4 : 1

        Label {
            x: 16; y: 18
            words: Translation.tr("CPU")
            after: " · " + SystemStats.coreCount + " " + Translation.tr("cores")
        }
        Text {
            anchors.right: parent.right
            anchors.rightMargin: 16
            y: 15
            visible: SystemStats.cpuFrequencyMHz > 0
            text: (SystemStats.cpuFrequencyMHz / 1000).toFixed(2) + " GHz"
            color: Theme.widget.textColorDim
            font.family: Theme.glass.mono
            font.pixelSize: Theme.widget.fontSizeSmall + 1
        }

        Row {
            id: cores
            x: 16
            y: 48
            width: parent.width - 32
            height: parent.height - y - 16
            readonly property real gap: SystemStats.coreCount > 16 ? 3 : 5
            spacing: gap

            Repeater {
                model: SystemStats.cpuCores
                delegate: Item {
                    id: core
                    required property var modelData
                    required property int index
                    width: (cores.width - (SystemStats.coreCount - 1) * cores.gap) / Math.max(1, SystemStats.coreCount)
                    height: cores.height

                    Rectangle {
                        id: track
                        width: parent.width
                        height: parent.height - number.height - 4
                        radius: Math.min(4, width / 2)
                        color: Theme.colors.outline
                        opacity: 0.5
                    }
                    Rectangle {
                        anchors.bottom: track.bottom
                        width: parent.width
                        height: Math.max(width > 8 ? 6 : 3, track.height * Math.min(1, core.modelData / 100))
                        radius: track.radius
                        color: root._ink(core.modelData)
                        Behavior on height { NumberAnimation { duration: Theme.animation.duration } }
                        Behavior on color { ColorAnimation { duration: Theme.animation.duration } }
                    }
                    Text {
                        id: number
                        anchors { bottom: parent.bottom; horizontalCenter: parent.horizontalCenter }
                        text: core.index
                        color: Theme.widget.textColorDim
                        font.family: Theme.glass.mono
                        font.pixelSize: Theme.widget.fontSizeSmall - 1
                    }
                }
            }
        }
    }

    // ── Memory and swap ───────────────────────────────────────────────────────
    Row {
        width: parent.width
        spacing: 12

        ShareWell {
            revision: root._revision
            opacity: SystemStats.stale ? 0.4 : 1
            width: SystemStats.swapTotalMiB > 0 ? (parent.width - parent.spacing) / 2 : parent.width
            label: Translation.tr("Memory")
            percent: SystemStats.ramUsedPercent
            history: SystemStats.ramHistory
            ink: SystemStats.ramUsedPercent >= 90 ? Theme.widget.colorCritical
               : SystemStats.ramUsedPercent >= 70 ? Theme.widget.colorWarn : Theme.colors.primary
            detail: Translation.tr("%1 used of %2")
                .arg((SystemStats.ramUsedMiB / 1024).toFixed(1) + " GiB")
                .arg((SystemStats.ramTotalMiB / 1024).toFixed(1) + " GiB")
        }
        ShareWell {
            revision: root._revision
            opacity: SystemStats.stale ? 0.4 : 1
            visible: SystemStats.swapTotalMiB > 0
            width: (parent.width - parent.spacing) / 2
            label: Translation.tr("Swap")
            percent: SystemStats.swapUsedPercent
            history: SystemStats.swapHistory
            ink: SystemStats.swapUsedPercent >= 70 ? Theme.widget.colorWarn : Theme.glass.cyan
            detail: Translation.tr("%1 used of %2")
                .arg((SystemStats.swapUsedMiB / 1024).toFixed(1) + " GiB")
                .arg((SystemStats.swapTotalMiB / 1024).toFixed(1) + " GiB")
        }
    }
}
