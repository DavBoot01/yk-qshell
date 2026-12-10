pragma ComponentBehavior: Bound

import QtQuick

import qs.themes
import qs.services
import qs.widgets

// HostGlance — the host over time, as btop has it, at the top of the processes (ProcessesPanel): the CPU —
// its usage, its clock, its temperature — as a graph, memory and swap as graphs, the load, the tasks and
// how long it has run; and beside them each core, its graph, its usage and its clock. The graphs span
// `span` seconds (1, 2 or 5 minutes, chosen here: ProcessesMenu.span), drawn again at each `revision`.
Item {
    id: root

    // ProcessesService.summary: the memory, the swap, the load, the tasks, the uptime.
    required property var summary
    required property int span
    required property int revision

    readonly property var s: root.summary
    readonly property real _memTotal: s ? s.memory.total_bytes : 1
    readonly property real _memUsed: s ? s.memory.total_bytes - s.memory.available_bytes : 0
    readonly property real _swapUsed: s && s.swap ? s.swap.total_bytes - s.swap.free_bytes : 0

    function _ink(pct: real): color {
        return pct >= 90 ? Theme.widget.colorCritical : pct >= 70 ? Theme.widget.colorWarn : Theme.widget.textColor
    }
    function _ghz(mhz: int): string { return (mhz / 1000).toFixed(1) }


    // ── The CPU, the memory, the swap ────────────────────────────────────
    Item {
        id: cpuBox
        anchors { top: parent.top; left: parent.left; bottom: parent.bottom }
        width: Math.round(parent.width * 0.57)

        Item {
            id: cpuHead
            height: 26
            Row {
                anchors { left: parent.left; verticalCenter: parent.verticalCenter }
                spacing: 10
                Text {
                    anchors.baseline: total.baseline
                    text: "CPU"
                    color: Theme.widget.textColorDim
                    font.family: Theme.widget.fontFamily
                    font.pixelSize: Theme.widget.fontSizeSmall
                    font.bold: true
                }
                Text {
                    id: total
                    text: SystemStats.cpuTotal + "%"
                    color: root._ink(SystemStats.cpuTotal)
                    font.family: Theme.widget.fontFamily
                    font.pixelSize: Theme.widget.fontSize + 4
                    font.bold: true
                }
                DimText {
                    anchors.baseline: total.baseline
                    text: [SystemStats.cpuFrequencyMHz > 0 ? root._ghz(SystemStats.cpuFrequencyMHz) + " GHz" : "",
                           Sensors.cpuCelsius >= 0 ? Sensors.cpuCelsius + " °C" : "",
                           SystemStats.coreCount + " " + Translation.tr("cores")].filter(t => t).join("  ·  ")
                    color: Sensors.cpu && Sensors.cpu.level === "critical" ? Theme.widget.colorCritical
                         : Sensors.cpu && Sensors.cpu.level === "high" ? Theme.widget.colorWarn : Theme.widget.textColorDim
                }
            }
            Segments {
                anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                options: [{ "id": 60, "label": "1m" }, { "id": 120, "label": "2m" }, { "id": 300, "label": "5m" }]
                current: root.span
                onChosen: id => ProcessesMenu.span = id
            }
        }

        Rectangle {
            id: cpuFrame
            anchors { top: cpuHead.bottom; topMargin: 6; left: parent.left; right: parent.right }
            height: 136
            radius: Theme.rounding.button
            color: Theme.widget.subtleBackground
            clip: true
            HistoryGraph {
                anchors { fill: parent; margins: 2 }
                opacity: SystemStats.stale ? 0.3 : 1
                values: SystemStats.cpuHistory
                span: root.span
                revision: root.revision
            }
            DimText { anchors { top: parent.top; left: parent.left; margins: 4 } text: "100"; opacity: 0.6 }
            // The readings stopped: the graphs stand still, and say so.
            Text {
                anchors.centerIn: parent
                visible: SystemStats.stale
                text: Translation.tr("No readings for %1").arg(Format.span(SystemStats.staleSeconds))
                color: Theme.widget.colorWarn
                font.family: Theme.widget.fontFamily
                font.pixelSize: Theme.widget.fontSizeSmall
                font.bold: true
            }
            DimText { anchors { bottom: parent.bottom; right: parent.right; margins: 4 } text: "−" + (root.span >= 120 ? root.span / 60 + "m" : root.span + "s"); opacity: 0.6 }
        }

        // Memory and swap, each its graph.
        Row {
            id: memRow
            anchors { top: cpuFrame.bottom; topMargin: 10; left: parent.left; right: parent.right }
            spacing: 12
            Repeater {
                model: [
                    { "k": "Memory", "pct": SystemStats.ramUsedPercent, "h": "ram",
                      "t": root.s ? Format.bytes(root._memUsed) + " / " + Format.bytes(root._memTotal) : SystemStats.ramUsedMiB + " MiB" },
                    { "k": "Swap", "pct": SystemStats.swapUsedPercent, "h": "swap",
                      "t": root.s && root.s.swap && root.s.swap.total_bytes > 0 ? Format.bytes(root._swapUsed) + " / " + Format.bytes(root.s.swap.total_bytes) : Translation.tr("none") }
                ]
                delegate: Column {
                    id: mem
                    required property var modelData
                    width: (memRow.width - memRow.spacing) / 2
                    spacing: 3
                    Item {
                        width: parent.width
                        height: memKey.implicitHeight
                        Text {
                            id: memKey
                            text: Translation.tr(mem.modelData.k) + "  " + mem.modelData.pct + "%"
                            color: root._ink(mem.modelData.pct)
                            font.family: Theme.widget.fontFamily
                            font.pixelSize: Theme.widget.fontSizeSmall
                            font.bold: true
                        }
                        DimText {
                            anchors { right: parent.right; left: memKey.right; leftMargin: 8; baseline: memKey.baseline }
                            horizontalAlignment: Text.AlignRight
                            text: mem.modelData.t
                            elide: Text.ElideLeft
                        }
                    }
                    Rectangle {
                        width: parent.width
                        height: 44
                        radius: Theme.rounding.button
                        color: Theme.widget.subtleBackground
                        clip: true
                        HistoryGraph {
                            anchors { fill: parent; margins: 2 }
                            opacity: SystemStats.stale ? 0.3 : 1
                            values: mem.modelData.h === "ram" ? SystemStats.ramHistory : SystemStats.swapHistory
                            span: root.span
                            revision: root.revision
                            grid: false
                        }
                    }
                }
            }
        }

        DimText {
            anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
            elide: Text.ElideRight
            text: root.s ? [Translation.tr("Load") + " " + root.s.load.map(l => l.toFixed(2)).join(" "),
                            root.s.tasks.total + " " + Translation.tr("tasks") + ", " + root.s.tasks.running + " " + Translation.tr("running")
                            + (root.s.tasks.zombie > 0 ? ", " + root.s.tasks.zombie + " zombie" : ""),
                            Translation.tr("Up") + " " + Format.span(root.s.uptime_s)].join("   ·   ") : ""
        }
    }

    // ── Each core ────────────────────────────────────────────────────────
    Item {
        id: coresBox
        anchors { top: parent.top; right: parent.right; bottom: parent.bottom; left: cpuBox.right; leftMargin: 18 }

        Item {
            id: coresHead
            height: 26
            Text {
                id: coresKey
                anchors { left: parent.left; verticalCenter: parent.verticalCenter }
                text: Translation.tr("Cores")
                color: Theme.widget.textColorDim
                font.family: Theme.widget.fontFamily
                font.pixelSize: Theme.widget.fontSizeSmall
                font.bold: true
            }
            DimText {
                anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                visible: SystemStats.cpuFrequencies.length > 0 && SystemStats.cpuFrequencyMHz > 0
                text: Translation.tr("busiest") + " C" + SystemStats.cpuCores.indexOf(Math.max(...SystemStats.cpuCores))
                      + "  ·  " + Translation.tr("fastest") + " " + root._ghz(Math.max(...SystemStats.cpuFrequencies)) + " GHz"
            }
        }

        Grid {
            id: cores
            opacity: SystemStats.stale ? 0.4 : 1
            anchors { top: coresHead.bottom; topMargin: 6; left: parent.left; right: parent.right; bottom: parent.bottom }
            readonly property int n: SystemStats.coreCount
            columns: n > 24 ? 3 : n > 8 ? 2 : 1
            readonly property int rowsCount: Math.max(1, Math.ceil(n / columns))
            columnSpacing: 14
            rowSpacing: 4
            readonly property real cellW: (width - (columns - 1) * columnSpacing) / columns
            readonly property real cellH: Math.min(30, (height - (rowsCount - 1) * rowSpacing) / rowsCount)
            flow: Grid.TopToBottom
            rows: rowsCount

            Repeater {
                model: SystemStats.coreCount
                delegate: Item {
                    id: core
                    required property int index
                    readonly property int pct: SystemStats.cpuCores[core.index] ?? 0
                    readonly property int mhz: SystemStats.cpuFrequencies[core.index] ?? 0
                    width: cores.cellW
                    height: cores.cellH
                    DimText {
                        id: coreName
                        width: 30
                        anchors.verticalCenter: parent.verticalCenter
                        text: "C" + core.index
                    }
                    Rectangle {
                        anchors { left: coreName.right; right: corePct.left; rightMargin: 6; top: parent.top; bottom: parent.bottom; topMargin: 2; bottomMargin: 2 }
                        radius: 3
                        color: Theme.widget.subtleBackground
                        clip: true
                        HistoryGraph {
                            anchors { fill: parent; margins: 1 }
                            values: SystemStats.coreHistory[core.index] ?? []
                            span: root.span
                            revision: root.revision
                            grid: false
                        }
                    }
                    Text {
                        id: corePct
                        anchors { right: coreMhz.left; verticalCenter: parent.verticalCenter }
                        width: 38
                        horizontalAlignment: Text.AlignRight
                        text: core.pct + "%"
                        color: root._ink(core.pct)
                        font.family: Theme.widget.fontFamily
                        font.pixelSize: Theme.widget.fontSizeSmall - 1
                        font.bold: core.pct >= 70
                    }
                    DimText {
                        id: coreMhz
                        anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                        width: core.mhz > 0 ? 34 : 0
                        horizontalAlignment: Text.AlignRight
                        text: core.mhz > 0 ? root._ghz(core.mhz) : ""
                    }
                }
            }
        }
    }
}
