pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls.Basic as QC

import qs.themes
import qs.services
import qs.widgets

// ProcessesPanel — the host's processes, in the middle of the screen (ProcessesMenu, contentId "processes"),
// as a task manager has them:
//
//   above    the host over time, as btop has it: the CPU — its usage, its clock, its temperature — as a graph,
//            memory and swap as graphs, the load, the tasks and how long it has run; and beside them each
//            core, its graph, its usage and its clock. The graphs span one, two or five minutes, kept by
//            SystemStats from the shell's start (the Plugin hw-monitor)
//   under    the pressure — how much of the last ten seconds some task waited for the CPU, the memory,
//            the disks (hw-monitor) —, the network's traffic (network) and the disks' (storage), over the
//            same minutes
//   then     the search, the order — CPU, memory, name, pid —, the tree, and whose processes are shown:
//            every account's, this one's, or another's picked among those seen
//   below    the processes, the busiest first: a click opens one, to its whole and to what can be done to it
//
// Everything comes from ProcessesService, from the Plugin processes; while the panel is open the summary
// flows and the list is read again every two seconds. Typing searches; Esc empties the search, then closes.
FocusScope {
    id: root

    // Done here (a choice made, an action that leaves): whoever shows it closes it.
    signal done()
    focus: true

    readonly property real preferredWidth: 1180
    readonly property real preferredHeight: 990

    readonly property var s: ProcessesService.summary
    readonly property real _memTotal: s ? s.memory.total_bytes : 1
    readonly property real _memUsed: s ? s.memory.total_bytes - s.memory.available_bytes : 0
    readonly property real _swapUsed: s && s.swap ? s.swap.total_bytes - s.swap.free_bytes : 0

    // The process opened, by pid and start: it stays opened while the list is read again.
    property string _open: ""
    // The accounts are shown to pick one.
    property bool _pickUser: false

    // The list, kept in place as it is read again: the rows change, the view and what is opened stay.
    ListModel {
        id: rows
        dynamicRoles: true
    }

    function _sync(): void {
        const list = ProcessesService.list
        for (let i = 0; i < list.length; i++) {
            if (i < rows.count)
                rows.set(i, list[i])
            else
                rows.append(list[i])
        }
        if (rows.count > list.length)
            rows.remove(list.length, rows.count - list.length)
    }

    Connections {
        target: ProcessesService
        function onListChanged(): void { root._sync() }
    }

    Component.onCompleted: {
        root._sync()
        ProcessesService.wanted = true
        search.input.forceActiveFocus()
    }
    Component.onDestruction: ProcessesService.wanted = false

    Keys.onPressed: event => {
        if (event.key === Qt.Key_Escape) {
            root.done()
            event.accepted = true
        }
    }

    // ── The host over time, as btop has it ────────────────────────────────────
    // The seconds the graphs span; the readings come from SystemStats, one a second, kept five minutes.
    property int span: ProcessesMenu.span
    property int _rev: 0
    Connections {
        target: SystemStats
        function onSampled(): void { root._rev++ }
    }
    property int _netRev: 0
    Connections {
        target: Network
        function onSampled(): void { root._netRev++ }
    }
    property int _ioRev: 0
    Connections {
        target: StorageService
        function onIoSampled(): void { root._ioRev++ }
    }
    function _rate(bps: real): string { return Format.bytes(bps) + "/s" }
    function _psi(v: real): string { return v < 0 ? "—" : v.toFixed(1) + "%" }

    function _ink(pct: real): color {
        return pct >= 90 ? Theme.widget.colorCritical : pct >= 70 ? Theme.widget.colorWarn : Theme.widget.textColor
    }
    function _ghz(mhz: int): string { return (mhz / 1000).toFixed(1) }

    Item {
        id: glance
        anchors { top: parent.top; left: parent.left; right: parent.right }
        height: 286

        // ── The CPU, the memory, the swap ────────────────────────────────────
        Item {
            id: cpuBox
            anchors { top: parent.top; left: parent.left; bottom: parent.bottom }
            width: Math.round(parent.width * 0.57)

            Item {
                id: cpuHead
                anchors { top: parent.top; left: parent.left; right: parent.right }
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
                    revision: root._rev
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
                                revision: root._rev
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
                anchors { top: parent.top; left: parent.left; right: parent.right }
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
                                revision: root._rev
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

    // ── Pressure, network, disks ──────────────────────────────────────────────
    // The network and the disks are read every 2 s: half as many readings span the same minutes.
    Row {
        id: trends
        anchors { top: glance.bottom; topMargin: 14; left: parent.left; right: parent.right }
        height: 92
        spacing: 14
        readonly property real cell: (width - 2 * spacing) / 3

        TrendBox {
            width: trends.cell
            height: parent.height
            title: Translation.tr("Pressure")
            span: root.span
            revision: root._rev
            floor: 5
            faded: SystemStats.stale
            series: [
                { "name": "CPU", "values": SystemStats.pressureHistory.cpu, "color": Theme.colors.primary, "text": root._psi(SystemStats.pressure.cpu) },
                { "name": Translation.tr("Mem"), "values": SystemStats.pressureHistory.memory, "color": Theme.widget.colorCritical, "text": root._psi(SystemStats.pressure.memory) },
                { "name": "I/O", "values": SystemStats.pressureHistory.io, "color": Theme.widget.colorWarn, "text": root._psi(SystemStats.pressure.io) }
            ]
        }
        TrendBox {
            width: trends.cell
            height: parent.height
            title: Translation.tr("Network")
            span: Math.round(root.span / 2)
            revision: root._netRev
            floor: 10240
            series: [
                { "name": "↓", "values": Network.rxHistory, "color": Theme.widget.colorOk, "text": root._rate(Network.rxBytesPerSec) },
                { "name": "↑", "values": Network.txHistory, "color": Theme.colors.primary, "text": root._rate(Network.txBytesPerSec) }
            ]
        }
        TrendBox {
            width: trends.cell
            height: parent.height
            title: Translation.tr("Disks")
            span: Math.round(root.span / 2)
            revision: root._ioRev
            floor: 102400
            series: [
                { "name": Translation.tr("read"), "values": StorageService.readHistory, "color": Theme.widget.colorOk, "text": root._rate(StorageService.readBps) },
                { "name": Translation.tr("write"), "values": StorageService.writeHistory, "color": Theme.widget.colorWarn, "text": root._rate(StorageService.writeBps) }
            ]
        }
    }

    // ── Search and order ──────────────────────────────────────────────────────
    Row {
        id: tools
        anchors { top: trends.bottom; topMargin: 16; left: parent.left; right: parent.right }
        spacing: 6

        SearchBox {
            id: search
            width: parent.width - order.width - treeButton.width - mine.width - who.width - 4 * parent.spacing
            hint: "Search a process by name"
            text: ProcessesService.search
            onTextChanged: ProcessesService.search = text
        }
        Row {
            id: order
            anchors.verticalCenter: parent.verticalCenter
            spacing: 4
            Repeater {
                model: [{ "k": "cpu", "t": "CPU" }, { "k": "memory", "t": "Memory" }, { "k": "name", "t": "Name" }, { "k": "pid", "t": "PID" }]
                delegate: PillButton {
                    required property var modelData
                    text: modelData.t
                    on: ProcessesService.sort === modelData.k
                    onClicked: ProcessesService.sort = modelData.k
                }
            }
        }
        PillButton {
            id: treeButton
            anchors.verticalCenter: parent.verticalCenter
            glyph: "󰙅"
            text: "Tree"
            on: ProcessesService.tree
            onClicked: ProcessesService.tree = !ProcessesService.tree
        }
        PillButton {
            id: mine
            anchors.verticalCenter: parent.verticalCenter
            glyph: "󰀄"
            text: "Mine"
            on: ProcessesService.mine
            onClicked: ProcessesService.user = ProcessesService.mine ? "" : ProcessesService.me
        }
        PillButton {
            id: who
            anchors.verticalCenter: parent.verticalCenter
            glyph: "󰀉"
            text: ProcessesService.user !== "" && !ProcessesService.mine ? ProcessesService.user : "Users"
            on: root._pickUser || (ProcessesService.user !== "" && !ProcessesService.mine)
            onClicked: root._pickUser = !root._pickUser
        }
    }

    // ── The accounts, to show one's processes ─────────────────────────────────
    Flow {
        id: accounts
        anchors { top: tools.bottom; topMargin: visible ? 8 : 0; left: parent.left; right: parent.right }
        height: visible ? implicitHeight : 0
        visible: root._pickUser
        spacing: 4
        Repeater {
            model: [""].concat(ProcessesService.users)
            delegate: PillButton {
                required property string modelData
                text: modelData === "" ? "Everyone" : modelData
                on: ProcessesService.user === modelData
                onClicked: {
                    ProcessesService.user = modelData
                    root._pickUser = false
                }
            }
        }
    }

    Banner {
        id: banner
        anchors { top: accounts.bottom; topMargin: visible ? 8 : 0; left: parent.left; right: parent.right }
        level: ProcessesService.lastError !== "" || ProcessesService.error !== "" ? 2 : 0
        glyph: level === 2 ? "󰀨" : "󰄬"
        text: ProcessesService.lastError || ProcessesService.error || ProcessesService.lastDone
    }

    // ── The heading of the list ───────────────────────────────────────────────
    Item {
        id: heading
        anchors { top: banner.bottom; topMargin: 10; left: parent.left; right: parent.right; leftMargin: 12; rightMargin: 22 }
        height: 18
        Text {
            anchors.left: parent.left
            text: Translation.tr("Name") + (ProcessesService.matched < ProcessesService.total
                  ? "  ·  " + ProcessesService.matched + " / " + ProcessesService.total : "  ·  " + ProcessesService.total)
            color: Theme.widget.textColorDim
            font.family: Theme.widget.fontFamily
            font.pixelSize: Theme.widget.fontSizeSmall - 1
            font.bold: true
        }
        Row {
            anchors.right: parent.right
            spacing: 8
            Repeater {
                model: [{ "t": "PID", "w": 60 }, { "t": "User", "w": 70 }, { "t": "CPU", "w": 60 }, { "t": "Memory", "w": 80 }, { "t": "Thr", "w": 30 }]
                delegate: Text {
                    required property var modelData
                    width: modelData.w
                    horizontalAlignment: modelData.t === "User" ? Text.AlignLeft : Text.AlignRight
                    text: Translation.tr(modelData.t)
                    color: Theme.widget.textColorDim
                    font.family: Theme.widget.fontFamily
                    font.pixelSize: Theme.widget.fontSizeSmall - 1
                    font.bold: true
                }
            }
        }
    }

    // ── The processes ─────────────────────────────────────────────────────────
    QC.ScrollView {
        anchors { top: heading.bottom; topMargin: 4; left: parent.left; right: parent.right; bottom: parent.bottom }
        clip: true
        QC.ScrollBar.horizontal.policy: QC.ScrollBar.AlwaysOff

        ListView {
            id: listView
            model: rows
            spacing: 1
            boundsBehavior: Flickable.StopAtBounds
            delegate: ProcessRow {
                required property var model
                width: listView.width - 10
                proc: model
                memTotal: root._memTotal
                expanded: root._open === model.pid + ":" + model.start
                onToggled: root._open = expanded ? "" : model.pid + ":" + model.start
            }
        }
    }

    Text {
        anchors.centerIn: parent
        visible: ProcessesService.list.length === 0
        text: ProcessesService.search !== "" ? Translation.tr("No process matches") : Translation.tr("Reading the processes…")
        color: Theme.widget.textColorDim
        font.family: Theme.widget.fontFamily
        font.pixelSize: Theme.widget.fontSize
    }
}
