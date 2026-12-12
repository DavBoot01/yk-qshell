pragma ComponentBehavior: Bound

import QtQuick

import qs.themes
import qs.widgets

// VolumeSlider — a press-and-drag volume track over [0, max], with a mark at 100 where overdrive begins.
// The wheel over it steps by `step`, never past 100 by stepping.
//
// Props: value, muted, max (150), step (5)
// Emits: moved(value) for every position asked
//
// As glass has it (Theme.glass): the track and fill a GlowBar (plain warn past 100, dim while muted), the
// handle light, with a glow.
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

    readonly property bool _glass: Theme.glass.enabled
    readonly property bool _over: root.value > 100 && !root.muted

    GlowBar {
        visible: root._glass
        anchors.fill: rail
        value: root._ratio
        glow: !root.muted
        opacity: root.muted ? 0.5 : 1
        from: root._over ? Theme.widget.colorWarn : root.muted ? Theme.widget.textColorDim : Theme.glass.meterFrom
        to: root._over ? Theme.widget.colorWarn : root.muted ? Theme.widget.textColorDim : Theme.glass.meterTo
    }

    // Track background
    Rectangle {
        id: rail
        visible: !root._glass
        anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter }
        height: 6
        radius: height / 2
        color:  Theme.colors.outline
    }

    // Fill up to the value
    Rectangle {
        visible: !root._glass
        anchors { left: rail.left; verticalCenter: rail.verticalCenter }
        width:  Math.max(rail.height, root._ratio * rail.width)
        height: rail.height
        radius: rail.radius
        color:  root.value > 100 && !root.muted ? Theme.widget.colorWarn : root._tint
        opacity: root.muted ? 0.5 : 1

        Behavior on color { ColorAnimation { duration: Theme.animation.duration } }
    }

    // 100 %: past it is overdrive
    Rectangle {
        visible: root.max > 100
        x:       rail.width * (100 / root.max)
        width:   1
        height:  rail.height + 6
        anchors.verticalCenter: rail.verticalCenter
        color:   Theme.widget.textColorDim
        opacity: 0.6
    }

    // Handle
    Rectangle {
        x:      root._ratio * (rail.width - width)
        anchors.verticalCenter: rail.verticalCenter
        width:  14
        height: 14
        radius: 7
        color:  root._glass ? (root.muted ? Theme.widget.textColorDim : "#f2f3f7")
              : root.value > 100 && !root.muted ? Theme.widget.colorWarn : root._tint
        border.width: root._glass ? 3 : 0
        border.color: root._over ? Theme.widget.colorWarn : Theme.glass.meterTo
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
            const ratio = Math.max(0, Math.min(1, (mx - 6) / rail.width))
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
