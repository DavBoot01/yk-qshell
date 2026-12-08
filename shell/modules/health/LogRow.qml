pragma ComponentBehavior: Bound

import QtQuick

import qs.themes
import qs.services
import qs.modules.common
import qs.modules.bluetooth

// LogRow — one entry of the journal: when, how urgent, who wrote it, and its message on one line; opened,
// the message whole and who wrote it — the unit, the program, its pid — and a button for the journal of
// that unit alone.
Rectangle {
    id: root

    required property var entry
    property bool expanded: false

    signal toggled()

    readonly property int _priority: Number(root.entry.PRIORITY ?? 6)
    readonly property string _unit: root.entry._SYSTEMD_UNIT ?? root.entry._SYSTEMD_USER_UNIT ?? ""
    readonly property string _who: root.entry.SYSLOG_IDENTIFIER ?? root.entry._COMM ?? (root._unit !== "" ? root._unit : "kernel")
    readonly property string _message: {
        const m = root.entry.MESSAGE
        if (m === null || m === undefined) return Translation.tr("(no message, or one too long to carry)")
        if (Array.isArray(m)) return String.fromCharCode.apply(null, m.slice(0, 2000))
        return String(m)
    }
    readonly property color _ink: root._priority <= 3 ? Theme.widget.colorCritical : root._priority === 4 ? Theme.widget.colorWarn
        : root._priority === 5 ? Theme.colors.primary : Theme.widget.textColorDim

    implicitHeight: column.implicitHeight + 6
    radius: Theme.rounding.button
    color: root.expanded ? Theme.widget.subtleBackground : hover.hovered ? Theme.widget.hoverBackground : "transparent"

    HoverHandler { id: hover }
    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: root.toggled()
    }

    Column {
        id: column
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 3; leftMargin: 8; rightMargin: 8 }
        spacing: 4

        Row {
            width: parent.width
            spacing: 8
            Text {
                id: time
                width: 64
                text: Qt.formatTime(new Date(Number(root.entry.__REALTIME_TIMESTAMP) / 1000), "hh:mm:ss")
                color: Theme.widget.textColorDim
                font.family: Theme.widget.fontFamily
                font.pixelSize: Theme.widget.fontSizeSmall - 1
            }
            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                width: 6; height: 6; radius: 3
                color: root._ink
            }
            Text {
                id: who
                width: 130
                text: root._who
                color: Theme.widget.textColorDim
                font.family: Theme.widget.fontFamily
                font.pixelSize: Theme.widget.fontSizeSmall - 1
                elide: Text.ElideRight
            }
            Text {
                width: parent.width - time.width - who.width - 6 - 3 * parent.spacing
                text: root.expanded ? root._message : root._message.replace(/\s+/g, " ")
                color: root._priority <= 4 ? root._ink : Theme.widget.textColor
                font.family: Theme.widget.fontFamily
                font.pixelSize: Theme.widget.fontSizeSmall - 1
                elide: root.expanded ? Text.ElideNone : Text.ElideRight
                wrapMode: root.expanded ? Text.WrapAnywhere : Text.NoWrap
                maximumLineCount: root.expanded ? 40 : 1
            }
        }

        Row {
            visible: root.expanded
            spacing: 14
            leftPadding: 72
            bottomPadding: 4
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: [Format.clock(Number(root.entry.__REALTIME_TIMESTAMP) / 1000),
                       HealthService.priorities[root._priority] ?? "",
                       root._unit, root.entry._EXE ?? root.entry._COMM ?? "",
                       root.entry._PID ? "pid " + root.entry._PID : ""].filter(s => s).join("  ·  ")
                color: Theme.widget.textColorDim
                font.family: Theme.widget.fontFamily
                font.pixelSize: Theme.widget.fontSizeSmall - 1
            }
            PillButton {
                visible: root._unit !== "" && HealthService.unit !== root._unit
                glyph: "󰈲"
                text: "Only this unit"
                onClicked: HealthService.unit = root._unit
            }
        }
    }
}
