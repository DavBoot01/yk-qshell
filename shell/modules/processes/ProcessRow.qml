pragma ComponentBehavior: Bound

import QtQuick

import qs.themes
import qs.services
import qs.modules.common
import qs.modules.bluetooth

// ProcessRow — one process in the list: its name, pid, owner, CPU and memory; opened, the whole of it — its
// command line, when it started, its cgroup, its I/O — and what can be done to it: end it, kill it, pause and
// resume it, lower or raise its priority. A process the Plugin will not act on says why instead. Kill asks
// twice.
Rectangle {
    id: root

    required property var proc
    property bool expanded: false
    property real memTotal: 1

    signal toggled()

    property var _whole: null
    // The kill asked once, kept by the service: the row may be drawn again before the second click.
    readonly property bool _killSure: ProcessesService.armed === root.proc.pid + ":" + root.proc.start

    readonly property bool _stopped: root.proc.state === "T"
    readonly property bool _acts: !root._whole || !root._whole.guard || root._whole.guard.acts

    function _read(): void {
        root._whole = null
        if (root.expanded)
            ProcessesService.details(root.proc.pid, root.proc.start, v => root._whole = v)
    }
    onExpandedChanged: root._read()
    Component.onCompleted: root._read()

    implicitHeight: column.implicitHeight + 8
    radius: Theme.rounding.button
    color: root.expanded ? Theme.widget.subtleBackground : hover.hovered ? Theme.widget.hoverBackground : "transparent"

    HoverHandler { id: hover }

    Column {
        id: column
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 4; leftMargin: 8; rightMargin: 8 }
        spacing: 6

        // The line: name · pid · user · CPU · memory · threads
        Item {
            width: parent.width
            height: 24

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: root.toggled()
            }

            // In the tree, a child sits under its parent; a process shown only for what runs under it is dim.
            readonly property int depth: root.proc.depth ?? 0
            Text {
                id: name
                anchors { left: parent.left; leftMargin: Math.min(parent.depth, 12) * 14; verticalCenter: parent.verticalCenter }
                width: parent.width - 330 - anchors.leftMargin
                text: (parent.depth > 0 ? "└ " : "") + (root._stopped ? "󰏤 " : "") + root.proc.name
                opacity: root.proc.context ? 0.45 : 1
                color: root.proc.kernel_thread ? Theme.widget.textColorDim : Theme.widget.textColor
                font.family: Theme.widget.fontFamily
                font.pixelSize: Theme.widget.fontSizeSmall
                font.bold: root.expanded
                elide: Text.ElideRight
            }
            Text {
                anchors { right: user.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
                width: 60
                horizontalAlignment: Text.AlignRight
                text: root.proc.pid
                color: Theme.widget.textColorDim
                font.family: Theme.widget.fontFamily
                font.pixelSize: Theme.widget.fontSizeSmall
            }
            Text {
                id: user
                anchors { right: cpu.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
                width: 70
                text: root.proc.user
                color: Theme.widget.textColorDim
                font.family: Theme.widget.fontFamily
                font.pixelSize: Theme.widget.fontSizeSmall
                elide: Text.ElideRight
            }
            Text {
                id: cpu
                anchors { right: mem.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
                width: 60
                horizontalAlignment: Text.AlignRight
                text: root.proc.cpu_percent.toFixed(1) + "%"
                color: root.proc.cpu_percent >= 90 ? Theme.widget.colorCritical : root.proc.cpu_percent >= 40 ? Theme.widget.colorWarn : Theme.widget.textColor
                font.family: Theme.widget.fontFamily
                font.pixelSize: Theme.widget.fontSizeSmall
            }
            Text {
                id: mem
                anchors { right: threads.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
                width: 80
                horizontalAlignment: Text.AlignRight
                text: Format.bytes(root.proc.rss_bytes)
                color: root.proc.rss_bytes / root.memTotal >= 0.25 ? Theme.widget.colorWarn : Theme.widget.textColor
                font.family: Theme.widget.fontFamily
                font.pixelSize: Theme.widget.fontSizeSmall
            }
            Text {
                id: threads
                anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                width: 30
                horizontalAlignment: Text.AlignRight
                text: root.proc.threads
                color: Theme.widget.textColorDim
                font.family: Theme.widget.fontFamily
                font.pixelSize: Theme.widget.fontSizeSmall
            }
        }

        // ── Opened: the whole of it, and what can be done ─────────────────────
        Column {
            visible: root.expanded
            width: parent.width
            spacing: 6

            Text {
                width: parent.width
                text: root._whole && root._whole.command_line ? root._whole.command_line : root.proc.command_line ?? ""
                visible: text !== ""
                color: Theme.widget.textColorDim
                font.family: Theme.widget.fontFamily
                font.pixelSize: Theme.widget.fontSizeSmall - 1
                wrapMode: Text.WrapAnywhere
                maximumLineCount: 4
                elide: Text.ElideRight
            }

            Flow {
                width: parent.width
                spacing: 18
                Repeater {
                    model: [
                        { "k": "State", "v": Translation.tr(ProcessesMenu.state(root.proc.state)) },
                        { "k": "Started", "v": Format.ago(root.proc.started_at * 1000) },
                        { "k": "CPU time", "v": Format.span(root.proc.cpu_time_s) },
                        { "k": "Priority", "v": "nice " + root.proc.nice },
                        { "k": "Parent", "v": String(root.proc.ppid) },
                        { "k": "Virtual", "v": Format.bytes(root.proc.virt_bytes) },
                        { "k": "Read", "v": root._whole && root._whole.io_read_bytes != null ? Format.bytes(root._whole.io_read_bytes) : "" },
                        { "k": "Written", "v": root._whole && root._whole.io_write_bytes != null ? Format.bytes(root._whole.io_write_bytes) : "" },
                        { "k": "Open files", "v": root._whole && root._whole.open_files != null ? String(root._whole.open_files) : "" },
                        { "k": "Belongs to", "v": root._whole ? root._whole.owner ?? "" : "" }
                    ].filter(f => f.v !== "")
                    delegate: Column {
                        required property var modelData
                        spacing: 1
                        Text {
                            text: Translation.tr(parent.modelData.k)
                            color: Theme.widget.textColorDim
                            font.family: Theme.widget.fontFamily
                            font.pixelSize: Theme.widget.fontSizeSmall - 1
                        }
                        Text {
                            text: parent.modelData.v
                            color: Theme.widget.textColor
                            font.family: Theme.widget.fontFamily
                            font.pixelSize: Theme.widget.fontSizeSmall
                        }
                    }
                }
            }

            Text {
                visible: !root._acts
                width: parent.width
                text: "󰒃  " + (root._whole && root._whole.guard ? root._whole.guard.reason : "")
                color: Theme.widget.colorWarn
                font.family: Theme.widget.fontFamily
                font.pixelSize: Theme.widget.fontSizeSmall
                wrapMode: Text.WordWrap
            }

            Flow {
                visible: root._acts
                width: parent.width
                spacing: 6
                bottomPadding: 4
                PillButton {
                    glyph: "󰅖"
                    text: "End"
                    onClicked: ProcessesService.signal(root.proc, "TERM")
                }
                PillButton {
                    danger: true
                    glyph: "󰚌"
                    text: root._killSure ? "Click again to kill" : "Kill"
                    onClicked: {
                        if (!root._killSure) {
                            ProcessesService.armed = root.proc.pid + ":" + root.proc.start
                            return
                        }
                        ProcessesService.armed = ""
                        ProcessesService.signal(root.proc, "KILL")
                    }
                }
                PillButton {
                    glyph: root._stopped ? "󰐊" : "󰏤"
                    text: root._stopped ? "Resume" : "Pause"
                    on: root._stopped
                    onClicked: ProcessesService.signal(root.proc, root._stopped ? "CONT" : "STOP")
                }
                PillButton {
                    glyph: "󰁅"
                    text: "Lower priority"
                    enabled: root.proc.nice < 19
                    onClicked: ProcessesService.renice(root.proc, root.proc.nice + 5)
                }
                PillButton {
                    glyph: "󰁝"
                    text: "Raise priority"
                    enabled: root.proc.nice > -20
                    onClicked: ProcessesService.renice(root.proc, root.proc.nice - 5)
                }
                PillButton {
                    glyph: "󰑓"
                    text: "Reload"
                    onClicked: ProcessesService.signal(root.proc, "HUP")
                }
            }
        }
    }
}
