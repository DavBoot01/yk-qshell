pragma ComponentBehavior: Bound

import QtQuick

import qs.themes

// BrightnessWidget — the screen's light in a bar chip: a sun that fills as the light rises, and its share.
// Hidden where no screen's light can be set (a desktop with an external monitor alone).
//
// The wheel over it emits stepped(n): n notches, positive up; a touchpad's fine scrolling is gathered into
// whole notches. Presentational: values are bound by the parent.
Item {
    id: root

    property bool available: false
    property int  percent:   0

    signal stepped(int steps)

    visible: root.available
    implicitWidth:  visible ? row.implicitWidth : 0
    implicitHeight: row.implicitHeight

    readonly property string _icon: root.percent < 15 ? "󰃞" : root.percent < 40 ? "󰃟" : root.percent < 75 ? "󰃝" : "󰃠"

    property real _wheel: 0
    WheelHandler {
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        onWheel: event => {
            root._wheel += event.angleDelta.y
            const steps = Math.trunc(root._wheel / 120)
            if (steps !== 0) {
                root._wheel -= steps * 120
                root.stepped(steps)
            }
        }
    }

    Row {
        id: row
        anchors.centerIn: parent
        spacing: 4

        Text {
            text: root._icon
            color: Theme.widget.textColor
            font.family:    Theme.widget.fontFamily
            font.pixelSize: Theme.widget.fontSize
            anchors.verticalCenter: parent.verticalCenter
        }
        Text {
            text: root.percent + "%"
            color: Theme.widget.textColorDim
            font.family:    Theme.widget.fontFamily
            font.pixelSize: Theme.widget.fontSize
            anchors.verticalCenter: parent.verticalCenter
        }
    }
}
