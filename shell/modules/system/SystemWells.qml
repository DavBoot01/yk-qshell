pragma ComponentBehavior: Bound

import QtQuick

import qs.themes
import qs.services
import qs.widgets

// SystemWells — the system page's readings as glass has them (Theme.glass), three cards sunk into the
// panel (Well):
//   CPU          its usage over the last minute, scaled to the highest reading in it (never below 10 %)
//   Memory       the share used, what of the whole, and the swap where there is one
//   Temp · Net   the CPU's temperature (Theme.glass.heat) and what comes and goes
Column {
    id: root

    spacing: 12

    // A reading came: the graph is drawn again.
    property int _revision: 0
    Connections {
        target: SystemStats
        function onSampled(): void { root._revision++ }
    }

    readonly property color _ramInk:
        SystemStats.ramUsedPercent >= 90 ? Theme.widget.colorCritical :
        SystemStats.ramUsedPercent >= 70 ? Theme.widget.colorWarn     :
                                           Theme.colors.primary
    readonly property real _tempLimit: Sensors.cpu?.critical || Sensors.cpu?.high || 100
    readonly property color _heat: Theme.glass.heat(Sensors.cpuCelsius, Theme.colors.primary,
                                                    Theme.widget.colorCritical, Sensors.level)

    function _rate(bps: real): string {
        if (bps >= 1048576) return (bps / 1048576).toFixed(1) + " MB/s"
        if (bps >= 1024)    return (bps / 1024).toFixed(1) + " KB/s"
        return bps + " B/s"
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
    // A share as a bar, 8 px.
    component Track: Rectangle {
        property real fraction: 0
        property color ink: Theme.colors.primary
        width: parent.width
        height: 8
        radius: 4
        color: Theme.colors.outline
        Rectangle {
            width: Math.max(parent.radius * 2, parent.width * Math.max(0, Math.min(1, parent.fraction)))
            height: parent.height
            radius: parent.radius
            color: parent.ink
            Behavior on width { NumberAnimation { duration: Theme.animation.duration } }
            Behavior on color { ColorAnimation { duration: Theme.animation.duration } }
        }
    }
    // The small line under a bar.
    component Detail: Text {
        color: Theme.widget.textColorDim
        font.family: Theme.glass.mono
        font.pixelSize: Theme.widget.fontSizeSmall + 1
        elide: Text.ElideRight
    }

    // ── CPU ───────────────────────────────────────────────────────────────────
    Well {
        width: parent.width
        height: 138
        opacity: SystemStats.stale ? 0.4 : 1

        Label {
            x: 16; y: 18
            words: Translation.tr("CPU")
            after: " · 60s"
        }
        Text {
            anchors.right: parent.right
            anchors.rightMargin: 16
            y: 10
            text: SystemStats.cpuTotal + "%"
            color: SystemStats.cpuTotal >= 90 ? Theme.widget.colorCritical
                 : SystemStats.cpuTotal >= 70 ? Theme.widget.colorWarn : Theme.glass.cyan
            font.family: Theme.glass.mono
            font.pixelSize: 24
            font.bold: true
        }
        HistoryGraph {
            x: 14
            width: parent.width - 28
            height: 72
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 14
            values: SystemStats.cpuHistory
            span: 60
            revision: root._revision
            max: {
                void root._revision
                return Math.max(10, ...SystemStats.cpuHistory.slice(-60)) * 1.15
            }
            color: Theme.glass.cyan
            grid: false
            fillAlpha: 0.10
            lineWidth: 2
        }
    }

    // ── Memory, and temperature with the network ──────────────────────────────
    Row {
        width: parent.width
        spacing: 12

        Well {
            width: (parent.width - parent.spacing) / 2
            height: memory.implicitHeight + 32
            opacity: SystemStats.stale ? 0.4 : 1

            Column {
                id: memory
                x: 16; y: 16
                width: parent.width - 32
                spacing: 10

                Item {
                    width: parent.width
                    height: memoryShare.implicitHeight
                    Label { anchors.verticalCenter: parent.verticalCenter; words: Translation.tr("Memory") }
                    Text {
                        id: memoryShare
                        anchors.right: parent.right
                        text: SystemStats.ramUsedPercent + "%"
                        color: Theme.widget.textColor
                        font.family: Theme.glass.mono
                        font.pixelSize: Theme.widget.fontSize
                        font.bold: true
                    }
                }
                Track { fraction: SystemStats.ramUsedPercent / 100; ink: root._ramInk }
                Detail {
                    width: parent.width
                    text: Translation.tr("%1 used of %2")
                        .arg((SystemStats.ramUsedMiB / 1024).toFixed(1) + " GiB")
                        .arg((SystemStats.ramTotalMiB / 1024).toFixed(1) + " GiB")
                }
                Detail {
                    width: parent.width
                    visible: SystemStats.swapTotalMiB > 0
                    text: Translation.tr("Swap") + " " + SystemStats.swapUsedPercent + "%"
                }
            }
        }

        Well {
            width: (parent.width - parent.spacing) / 2
            height: Math.max(heat.implicitHeight, memory.implicitHeight) + 32

            Column {
                id: heat
                x: 16; y: 16
                width: parent.width - 32
                spacing: 10

                Item {
                    width: parent.width
                    height: degrees.implicitHeight
                    Label {
                        anchors.verticalCenter: parent.verticalCenter
                        words: Translation.tr("Temperature") + " · " + Translation.tr("Network")
                    }
                    Text {
                        id: degrees
                        anchors.right: parent.right
                        text: Sensors.cpuCelsius < 0 ? "—" : Sensors.cpuCelsius + " °C"
                        color: root._heat
                        font.family: Theme.glass.mono
                        font.pixelSize: Theme.widget.fontSize
                        font.bold: true
                    }
                }
                Track { fraction: Sensors.cpuCelsius / root._tempLimit; ink: root._heat }
                Detail {
                    width: parent.width
                    text: Network.connected
                        ? "↓ " + root._rate(Network.rxBytesPerSec) + "   ↑ " + root._rate(Network.txBytesPerSec)
                        : "—"
                }
            }
        }
    }
}
