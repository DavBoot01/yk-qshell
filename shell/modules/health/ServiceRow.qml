pragma ComponentBehavior: Bound

import QtQuick

import qs.themes
import qs.services
import qs.modules.common
import qs.modules.bluetooth

// ServiceRow — one service: its state as a dot, its name and description, whether it starts at boot; opened,
// what systemd says of it — since when, its main process, its memory and tasks, its restarts, where its
// file is — and what can be done: start, stop, restart, reload, enable, disable, forget a failure, and its
// journal. A change of a system service may have polkit ask for the password.
Rectangle {
    id: root

    required property var service
    property string scope: "system"
    property bool expanded: false

    signal toggled()

    property var _whole: null
    readonly property string _tone: HealthMenu.tone(root.service.active_state)
    readonly property bool _busy: HealthService.busy === root.service.name
    readonly property bool _active: root.service.active_state === "active"
    readonly property bool _enabled: root.service.unit_file_state === "enabled"
    readonly property bool _static: ["static", "generated", "transient", "indirect", "alias"].includes(root.service.unit_file_state ?? "")

    function _read(): void {
        root._whole = null
        if (root.expanded)
            HealthService.show(root.service.name, root.scope, v => root._whole = v)
    }
    onExpandedChanged: root._read()
    Component.onCompleted: root._read()

    implicitHeight: column.implicitHeight + 10
    radius: Theme.rounding.button
    color: root.expanded ? Theme.widget.subtleBackground : hover.hovered ? Theme.widget.hoverBackground : "transparent"

    HoverHandler { id: hover }

    Column {
        id: column
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 5; leftMargin: 10; rightMargin: 10 }
        spacing: 6

        Item {
            width: parent.width
            height: Math.max(26, line.implicitHeight)

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: root.toggled()
            }

            Rectangle {
                id: dot
                anchors { left: parent.left; verticalCenter: parent.verticalCenter }
                width: 8; height: 8; radius: 4
                color: root._tone === "ok" ? Theme.colors.primary : root._tone === "bad" ? Theme.widget.colorCritical
                     : root._tone === "busy" ? Theme.widget.colorWarn : Theme.colors.outline
            }

            Column {
                id: line
                anchors { left: dot.right; leftMargin: 10; right: status.left; rightMargin: 10; verticalCenter: parent.verticalCenter }
                spacing: 1
                Text {
                    width: parent.width
                    text: root.service.name.replace(/\.service$/, "")
                    color: Theme.widget.textColor
                    font.family: Theme.widget.fontFamily
                    font.pixelSize: Theme.widget.fontSizeSmall
                    font.bold: root.expanded || root._tone === "bad"
                    elide: Text.ElideRight
                }
                Text {
                    visible: text !== ""
                    width: parent.width
                    text: root.service.description ?? ""
                    color: Theme.widget.textColorDim
                    font.family: Theme.widget.fontFamily
                    font.pixelSize: Theme.widget.fontSizeSmall - 1
                    elide: Text.ElideRight
                }
            }

            Text {
                id: status
                anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                text: root._busy ? "󰔟 " + Translation.tr("working…")
                    : Translation.tr(({ "dead": "stopped", "exited": "done", "running": "running", "failed": "failed",
                                       "auto-restart": "restarting", "start": "starting", "stop": "stopping" })[root.service.sub_state] ?? root.service.sub_state)
                      + (root._enabled ? "  ·  " + Translation.tr("at boot") : "")
                color: root._tone === "bad" ? Theme.widget.colorCritical : Theme.widget.textColorDim
                font.family: Theme.widget.fontFamily
                font.pixelSize: Theme.widget.fontSizeSmall - 1
            }
        }

        Column {
            visible: root.expanded
            width: parent.width
            spacing: 8

            Flow {
                width: parent.width
                spacing: 18
                Repeater {
                    model: !root._whole ? [] : [
                        { "k": "Since", "v": root._whole.state_change_usec ? Format.ago(root._whole.state_change_usec / 1000) : "" },
                        { "k": "Main process", "v": root._whole.main_pid ? String(root._whole.main_pid) : "" },
                        { "k": "Memory", "v": root._whole.memory_current != null ? Format.bytes(root._whole.memory_current) : "" },
                        { "k": "Tasks", "v": root._whole.tasks_current != null ? String(root._whole.tasks_current) : "" },
                        { "k": "CPU time", "v": root._whole.cpu_usage_nsec != null ? Format.span(root._whole.cpu_usage_nsec / 1e9) : "" },
                        { "k": "Restarts", "v": root._whole.n_restarts ? String(root._whole.n_restarts) : "" },
                        { "k": "Result", "v": root._whole.result && root._whole.result !== "success" ? root._whole.result : "" },
                        { "k": "Next run", "v": root._whole.next_elapse_usec ? Format.clock(root._whole.next_elapse_usec / 1000) : "" },
                        { "k": "File", "v": root._whole.fragment_path ?? "" }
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

            Flow {
                width: parent.width
                spacing: 6
                bottomPadding: 4
                enabled: !root._busy
                PillButton {
                    visible: !root._active
                    glyph: "󰐊"
                    text: "Start"
                    onClicked: HealthService.act("start", root.service.name, root.scope)
                }
                PillButton {
                    visible: root._active
                    glyph: "󰓛"
                    text: "Stop"
                    onClicked: HealthService.act("stop", root.service.name, root.scope)
                }
                PillButton {
                    glyph: "󰑓"
                    text: "Restart"
                    onClicked: HealthService.act("restart", root.service.name, root.scope)
                }
                PillButton {
                    visible: root._active
                    glyph: "󰑐"
                    text: "Reload"
                    onClicked: HealthService.act("reload", root.service.name, root.scope)
                }
                PillButton {
                    visible: !root._static
                    glyph: root._enabled ? "󰜺" : "󰄬"
                    text: root._enabled ? "Don't start at boot" : "Start at boot"
                    on: root._enabled
                    onClicked: HealthService.act(root._enabled ? "disable" : "enable", root.service.name, root.scope)
                }
                PillButton {
                    visible: root._tone === "bad"
                    glyph: "󰆴"
                    text: "Forget the failure"
                    onClicked: HealthService.act("reset-failed", root.service.name, root.scope)
                }
                PillButton {
                    glyph: "󰌱"
                    text: "Journal"
                    onClicked: {
                        HealthService.unit = root.service.name
                        HealthMenu.view = "logs"
                    }
                }
            }
        }
    }
}
