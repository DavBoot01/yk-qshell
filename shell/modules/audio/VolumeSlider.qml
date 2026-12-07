pragma ComponentBehavior: Bound

import QtQuick

import qs.themes

// VolumeSlider — a press-and-drag volume track over [0, max], with a mark at 100 where overdrive begins.
// The wheel over it steps by `step`, never past 100 by stepping.
//
// Props: value, muted, max (150), step (5)
// Emits: moved(value) for every position asked
Item {
    id: root

    property int  value: 0
    property bool muted: false
    property int  max:   150
    property int  step:  5

    signal moved(int value)

    implicitHeight: 14

    readonly property real _ratio: Math.max(0, Math.min(1, root.value / root.max))
    readonly property color _tint: root.muted ? Theme.widget.textColorDim : Theme.colors.primary

    // Track background
    Rectangle {
        id: track
        anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter }
        height: 6
        radius: height / 2
        color:  Theme.colors.outline
    }

    // Fill up to the value
    Rectangle {
        anchors { left: track.left; verticalCenter: track.verticalCenter }
        width:  Math.max(track.height, root._ratio * track.width)
        height: track.height
        radius: track.radius
        color:  root.value > 100 && !root.muted ? Theme.widget.colorWarn : root._tint
        opacity: root.muted ? 0.5 : 1

        Behavior on color { ColorAnimation { duration: Theme.animation.duration } }
    }

    // 100 %: past it is overdrive
    Rectangle {
        visible: root.max > 100
        x:       track.width * (100 / root.max)
        width:   1
        height:  track.height + 6
        anchors.verticalCenter: track.verticalCenter
        color:   Theme.widget.textColorDim
        opacity: 0.6
    }

    // Handle
    Rectangle {
        x:      root._ratio * (track.width - width)
        anchors.verticalCenter: track.verticalCenter
        width:  14
        height: 14
        radius: 7
        color:  root.value > 100 && !root.muted ? Theme.widget.colorWarn : root._tint
        scale:  drag.pressed || drag.containsMouse ? 1.15 : 1

        Behavior on color { ColorAnimation { duration: Theme.animation.duration } }
        Behavior on scale { NumberAnimation { duration: 80 } }
    }

    MouseArea {
        id: drag
        anchors.fill: parent
        anchors.margins: -6
        hoverEnabled: true
        cursorShape:  Qt.PointingHandCursor
        preventStealing: true

        function _setFromX(mx: real): void {
            const ratio = Math.max(0, Math.min(1, (mx - 6) / track.width))
            root.moved(Math.round(ratio * root.max))
        }

        onPressed:         mouse => _setFromX(mouse.x)
        onPositionChanged: mouse => { if (pressed) _setFromX(mouse.x) }
    }

    // One notch is 120 eighths of a degree; a touchpad sends less at a time.
    property real _wheel: 0
    WheelHandler {
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        onWheel: event => {
            root._wheel += event.angleDelta.y
            const steps = Math.trunc(root._wheel / 120)
            if (steps === 0)
                return
            root._wheel -= steps * 120
            const target = root.value + steps * root.step
            root.moved(Math.max(0, steps > 0 ? Math.min(target, Math.max(100, root.value)) : target))
        }
    }
}
