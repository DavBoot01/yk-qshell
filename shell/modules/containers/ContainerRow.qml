pragma ComponentBehavior: Bound

import QtQuick

import qs.themes
import qs.services
import qs.modules.common
import qs.modules.bluetooth

// ContainerRow — one container: its state as a dot, its name, its image and what the engine says of it, its
// ports; opened, its last lines of output, read again on demand, what the engine records of it — when it
// started, its command, its mounts, its networks, its restarts — and what can be done: start, stop,
// restart, pause, resume, kill, remove. Remove and kill ask twice. A container the application protects
// says so, and is not acted on.
Rectangle {
    id: root

    required property var container
    property bool expanded: false

    signal toggled()

    property var _lines: []
    property var _record: null
    property string _armed: ""

    readonly property string _state: root.container.state
    readonly property bool _running: root._state === "running"
    readonly property bool _paused: root._state === "paused"
    readonly property bool _busy: ContainersService.busy === root.container.id

    function _read(): void {
        root._armed = ""
        if (!root.expanded)
            return
        ContainersService.logs(root.container.id, 60, lines => root._lines = lines)
        ContainersService.inspect(root.container.id, "container", v => root._record = v)
    }
    onExpandedChanged: root._read()
    Component.onCompleted: root._read()

    function _twice(verb: string, extra: var): void {
        if (root._armed !== verb) {
            root._armed = verb
            return
        }
        root._armed = ""
        ContainersService.act(verb, root.container.id, extra)
    }

    readonly property var _ports: (root.container.ports ?? []).map(p =>
        typeof p === "string" ? p : (p.public_port ? (p.ip && p.ip !== "0.0.0.0" ? p.ip + ":" : "") + p.public_port + "→" : "") + p.private_port + "/" + (p.type ?? "tcp"))

    implicitHeight: column.implicitHeight + 12
    radius: Theme.rounding.button
    color: root.expanded ? Theme.widget.subtleBackground : hover.hovered ? Theme.widget.hoverBackground : "transparent"

    HoverHandler { id: hover }

    Column {
        id: column
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 6; leftMargin: 10; rightMargin: 10 }
        spacing: 8

        Item {
            width: parent.width
            height: Math.max(30, info.implicitHeight)

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: root.toggled()
            }

            Rectangle {
                id: dot
                anchors { left: parent.left; verticalCenter: parent.verticalCenter }
                width: 9; height: 9; radius: 5
                color: root._running ? (root.container.health === "unhealthy" ? Theme.widget.colorCritical : Theme.colors.primary)
                     : root._paused || root._state === "restarting" ? Theme.widget.colorWarn
                     : root._state === "dead" ? Theme.widget.colorCritical : Theme.colors.outline
            }

            Column {
                id: info
                anchors { left: dot.right; leftMargin: 12; right: quick.left; rightMargin: 10; verticalCenter: parent.verticalCenter }
                spacing: 2
                Text {
                    width: parent.width
                    text: root.container.name + (root.container.protected ? "  󰒃" : "")
                    color: Theme.widget.textColor
                    font.family: Theme.widget.fontFamily
                    font.pixelSize: Theme.widget.fontSize
                    font.bold: root._running
                    elide: Text.ElideRight
                }
                Text {
                    width: parent.width
                    text: [root.container.image.length > 60 ? root.container.image.substring(0, 60) + "…" : root.container.image,
                           root.container.status,
                           root.container.health && root.container.health !== "" ? root.container.health : "",
                           root._ports.join(", ")].filter(s => s).join("  ·  ")
                    color: Theme.widget.textColorDim
                    font.family: Theme.widget.fontFamily
                    font.pixelSize: Theme.widget.fontSizeSmall
                    elide: Text.ElideRight
                }
            }

            // Start or stop, a click away without opening it.
            Row {
                id: quick
                anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                spacing: 4
                visible: !root.container.protected
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: root._busy
                    text: "󰔟"
                    color: Theme.widget.textColorDim
                    font.family: Theme.widget.fontFamily
                    font.pixelSize: Theme.widget.fontSize
                }
                PillButton {
                    visible: !root._busy
                    glyph: root._running || root._paused ? "󰓛" : "󰐊"
                    onClicked: ContainersService.act(root._running || root._paused ? "stop" : "start", root.container.id)
                }
            }
        }

        // ── Opened ────────────────────────────────────────────────────────────
        Flow {
            visible: root.expanded && !root.container.protected
            width: parent.width
            spacing: 6
            enabled: !root._busy
            PillButton { visible: !root._running && !root._paused; glyph: "󰐊"; text: "Start"; onClicked: ContainersService.act("start", root.container.id) }
            PillButton { visible: root._running || root._paused; glyph: "󰓛"; text: "Stop"; onClicked: ContainersService.act("stop", root.container.id) }
            PillButton { glyph: "󰑓"; text: "Restart"; onClicked: ContainersService.act("restart", root.container.id) }
            PillButton { visible: root._running; glyph: "󰏤"; text: "Pause"; onClicked: ContainersService.act("pause", root.container.id) }
            PillButton { visible: root._paused; glyph: "󰐊"; text: "Resume"; on: true; onClicked: ContainersService.act("unpause", root.container.id) }
            PillButton {
                visible: root._running || root._paused
                danger: true
                glyph: "󰚌"
                text: root._armed === "kill" ? "Click again to kill" : "Kill"
                onClicked: root._twice("kill")
            }
            PillButton {
                visible: !root._running
                danger: true
                glyph: "󰆴"
                text: root._armed === "remove" ? "Click again to remove" : "Remove"
                onClicked: root._twice("remove", { "force": false })
            }
            PillButton { glyph: "󰑐"; text: "Read the output again"; onClicked: root._read() }
        }

        Text {
            visible: root.expanded && root.container.protected
            text: "󰒃  " + Translation.tr("The application protects this container")
            color: Theme.widget.colorWarn
            font.family: Theme.widget.fontFamily
            font.pixelSize: Theme.widget.fontSizeSmall
        }

        Flow {
            visible: root.expanded && root._record !== null
            width: parent.width
            spacing: 18
            Repeater {
                model: !root._record ? [] : [
                    { "k": "Started", "v": root._record.State && root._record.State.StartedAt && !root._record.State.StartedAt.startsWith("0001")
                                             ? Format.ago(Date.parse(root._record.State.StartedAt)) : "" },
                    { "k": "Exit code", "v": root._record.State && !root._running && root._record.State.ExitCode != null ? String(root._record.State.ExitCode) : "" },
                    { "k": "Restarts", "v": root._record.RestartCount ? String(root._record.RestartCount) : "" },
                    { "k": "Networks", "v": root._record.NetworkSettings && root._record.NetworkSettings.Networks ? Object.keys(root._record.NetworkSettings.Networks).join(", ") : "" },
                    { "k": "Mounts", "v": (root._record.Mounts ?? []).map(m => (m.Source || m.Name || "") + " → " + m.Destination).join(", ") },
                    { "k": "Command", "v": root.container.command ?? "" }
                ].filter(f => f.v !== "")
                delegate: Column {
                    required property var modelData
                    width: Math.min(implicitWidth, column.width)
                    spacing: 1
                    Text {
                        text: Translation.tr(parent.modelData.k)
                        color: Theme.widget.textColorDim
                        font.family: Theme.widget.fontFamily
                        font.pixelSize: Theme.widget.fontSizeSmall - 1
                    }
                    Text {
                        width: Math.min(implicitWidth, column.width)
                        text: parent.modelData.v
                        color: Theme.widget.textColor
                        font.family: Theme.widget.fontFamily
                        font.pixelSize: Theme.widget.fontSizeSmall
                        elide: Text.ElideRight
                    }
                }
            }
        }

        // The output, its last lines, stderr tinted.
        Rectangle {
            visible: root.expanded
            width: parent.width
            height: Math.min(220, out.implicitHeight + 16)
            radius: Theme.rounding.button
            color: Qt.rgba(0, 0, 0, 0.25)
            clip: true
            Flickable {
                id: outFlick
                anchors { fill: parent; margins: 8 }
                contentHeight: out.implicitHeight
                boundsBehavior: Flickable.StopAtBounds
                onContentHeightChanged: contentY = Math.max(0, contentHeight - height)
                Column {
                    id: out
                    width: outFlick.width
                    Repeater {
                        model: root._lines
                        delegate: Text {
                            required property var modelData
                            width: out.width
                            text: modelData.text
                            color: modelData.stream === "stderr" ? Theme.widget.colorWarn : Theme.widget.textColor
                            font.family: Theme.widget.fontFamily
                            font.pixelSize: Theme.widget.fontSizeSmall - 1
                            wrapMode: Text.WrapAnywhere
                        }
                    }
                    Text {
                        visible: root._lines.length === 0
                        text: Translation.tr("No output")
                        color: Theme.widget.textColorDim
                        font.family: Theme.widget.fontFamily
                        font.pixelSize: Theme.widget.fontSizeSmall - 1
                    }
                }
            }
        }
    }
}
