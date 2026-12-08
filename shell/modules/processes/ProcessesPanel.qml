pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls.Basic as QC

import qs.themes
import qs.services
import qs.modules.common
import qs.modules.bluetooth

// ProcessesPanel — the host's processes, in the middle of the screen (ProcessesMenu, contentId "processes"),
// as a task manager has them:
//
//   above    the host at a glance: CPU, memory and swap as bars, the load, the tasks and how long it has run
//   then     the search, the order — CPU, memory, name, pid — and whether only this account's are shown
//   below    the processes, the busiest first: a click opens one, to its whole and to what can be done to it
//
// Everything comes from ProcessesService, from the Plugin processes; while the panel is open the summary
// flows and the list is read again every two seconds. Typing searches; Esc empties the search, then closes.
FocusScope {
    id: root
    focus: true

    readonly property real preferredWidth: 820
    readonly property real preferredHeight: 680

    readonly property var s: ProcessesService.summary
    readonly property real _memTotal: s ? s.memory.total_bytes : 1
    readonly property real _memUsed: s ? s.memory.total_bytes - s.memory.available_bytes : 0
    readonly property real _swapUsed: s && s.swap ? s.swap.total_bytes - s.swap.free_bytes : 0

    // The process opened, by pid and start: it stays opened while the list is read again.
    property string _open: ""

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
            PanelManager.close()
            event.accepted = true
        }
    }

    // ── The host at a glance ──────────────────────────────────────────────────
    Row {
        id: glance
        anchors { top: parent.top; left: parent.left; right: parent.right }
        spacing: 14

        Repeater {
            model: [
                { "k": "CPU", "v": root.s ? root.s.cpu_percent / 100 : 0,
                  "t": root.s ? Format.percent(root.s.cpu_percent) + " · " + root.s.ncpu + " " + Translation.tr("cores") : "" },
                { "k": "Memory", "v": root._memUsed / root._memTotal,
                  "t": root.s ? Format.bytes(root._memUsed) + " / " + Format.bytes(root._memTotal) : "" },
                { "k": "Swap", "v": root.s && root.s.swap && root.s.swap.total_bytes > 0 ? root._swapUsed / root.s.swap.total_bytes : 0,
                  "t": root.s && root.s.swap && root.s.swap.total_bytes > 0 ? Format.bytes(root._swapUsed) + " / " + Format.bytes(root.s.swap.total_bytes) : Translation.tr("none") }
            ]
            delegate: Column {
                required property var modelData
                width: (glance.width - 3 * glance.spacing) / 4
                spacing: 4
                Row {
                    width: parent.width
                    Text {
                        id: key
                        text: Translation.tr(parent.parent.modelData.k)
                        color: Theme.widget.textColorDim
                        font.family: Theme.widget.fontFamily
                        font.pixelSize: Theme.widget.fontSizeSmall
                        font.bold: true
                    }
                    Text {
                        width: parent.width - key.width
                        horizontalAlignment: Text.AlignRight
                        text: parent.parent.modelData.t
                        color: Theme.widget.textColor
                        font.family: Theme.widget.fontFamily
                        font.pixelSize: Theme.widget.fontSizeSmall - 1
                        elide: Text.ElideLeft
                    }
                }
                Meter {
                    width: parent.width
                    height: 8
                    value: parent.modelData.v
                    warn: 0.7
                    critical: 0.9
                }
            }
        }

        Column {
            width: (glance.width - 3 * glance.spacing) / 4
            spacing: 2
            Text {
                text: root.s ? Translation.tr("Load") + "  " + root.s.load.map(l => l.toFixed(2)).join("  ") : ""
                color: Theme.widget.textColor
                font.family: Theme.widget.fontFamily
                font.pixelSize: Theme.widget.fontSizeSmall - 1
            }
            Text {
                text: root.s ? root.s.tasks.total + " " + Translation.tr("tasks") + ", " + root.s.tasks.running + " " + Translation.tr("running")
                               + (root.s.tasks.zombie > 0 ? ", " + root.s.tasks.zombie + " zombie" : "") : ""
                color: Theme.widget.textColorDim
                font.family: Theme.widget.fontFamily
                font.pixelSize: Theme.widget.fontSizeSmall - 1
            }
            Text {
                text: root.s ? Translation.tr("Up") + " " + Format.span(root.s.uptime_s) : ""
                color: Theme.widget.textColorDim
                font.family: Theme.widget.fontFamily
                font.pixelSize: Theme.widget.fontSizeSmall - 1
            }
        }
    }

    // ── Search and order ──────────────────────────────────────────────────────
    Row {
        id: tools
        anchors { top: glance.bottom; topMargin: 16; left: parent.left; right: parent.right }
        spacing: 6

        SearchBox {
            id: search
            width: parent.width - order.width - mine.width - 2 * parent.spacing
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
            id: mine
            anchors.verticalCenter: parent.verticalCenter
            glyph: "󰀄"
            text: "Mine"
            on: ProcessesService.mine
            onClicked: ProcessesService.mine = !ProcessesService.mine
        }
    }

    Banner {
        id: banner
        anchors { top: tools.bottom; topMargin: visible ? 8 : 0; left: parent.left; right: parent.right }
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
