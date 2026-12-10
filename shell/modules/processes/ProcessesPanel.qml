pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls.Basic as QC

import qs.themes
import qs.services
import qs.widgets

// ProcessesPanel — the host's processes, in the middle of the screen (ProcessesMenu, contentId "processes"),
// as a task manager has them:
//
//   above    the host over time, as btop has it (HostGlance): the CPU, memory and swap, the load, the
//            tasks, the uptime, and each core. The graphs span one, two or five minutes, kept by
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

    HostGlance {
        id: glance
        anchors { top: parent.top; left: parent.left; right: parent.right }
        height:   286
        summary:  root.s
        span:     root.span
        revision: root._rev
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
