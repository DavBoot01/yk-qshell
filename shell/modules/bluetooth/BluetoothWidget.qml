pragma ComponentBehavior: Bound

import QtQuick

import qs.themes

// BluetoothWidget — compact Bluetooth indicator for the bar chip.
//
// Off, on, or on with devices connected (their count beside the icon); a pairing or a file offered waiting
// for the person shows in the warning colour. While files move, a thin bar under the icon fills as they go.
// Presentational: values are bound by the parent.
Item {
    id: root

    property bool available: false
    property bool powered:   false
    property int  connected: 0
    property bool asking:    false
    // How far the files in flight have gone, 0 to 1; -1 when none moves.
    property real progress:  -1

    implicitWidth:  row.implicitWidth
    implicitHeight: row.implicitHeight
    visible: root.available

    Row {
        id: row
        anchors.centerIn: parent
        spacing: 4

        Text {
            id: icon
            text: !root.powered ? "󰂲" : root.connected > 0 ? "󰂱" : "󰂯"
            color: root.asking ? Theme.widget.colorWarn
                 : root.connected > 0 ? Theme.widget.textColor
                 : Theme.widget.textColorDim
            font.family:    Theme.widget.fontFamily
            font.pixelSize: Theme.widget.fontSize
            anchors.verticalCenter: parent.verticalCenter

            Behavior on color { ColorAnimation { duration: Theme.animation.duration } }
        }

        Text {
            visible: root.powered && root.connected > 0
            text: root.connected
            color: Theme.widget.textColorDim
            font.family:    Theme.widget.fontFamily
            font.pixelSize: Theme.widget.fontSize
            anchors.verticalCenter: parent.verticalCenter
        }
    }

    // ── Files moving ──────────────────────────────────────────────────────────
    Rectangle {
        visible: root.progress >= 0
        anchors { horizontalCenter: row.horizontalCenter; top: row.bottom; topMargin: 1 }
        width: Math.max(14, row.width)
        height: 2
        radius: 1
        color: Theme.widget.subtleBackground

        Rectangle {
            anchors { left: parent.left; top: parent.top; bottom: parent.bottom }
            width: parent.width * Math.max(0.06, root.progress)
            radius: 1
            color: Theme.widget.colorOk
            Behavior on width { NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }
        }
    }
}
