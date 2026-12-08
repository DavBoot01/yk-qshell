pragma ComponentBehavior: Bound

import QtQuick

import qs.themes

// RangeSlider — a press-and-drag track over [min, max] in steps of `step`, with a tick where the default
// sits. It shows `value` until dragged, then where the drag is; the wheel steps it.
//
// Props: value, min, max, step, origin (the default, marked), enabled
// Emits: moved(value) while dragged or stepped, at most every 120 ms, and released(value) at the end
Item {
    id: root

    property real value: 0
    property real min: 0
    property real max: 100
    property real step: 1
    property real origin: NaN

    signal moved(real value)
    signal released(real value)

    implicitHeight: 18

    property bool _dragging: false
    property real _at: 0
    readonly property real _shown: root._dragging ? root._at : root.value
    function _ratio(v: real): real { return root.max > root.min ? Math.max(0, Math.min(1, (v - root.min) / (root.max - root.min))) : 0 }

    function _snap(v: real): real {
        const s = Math.max(root.step, 1e-9)
        return Math.max(root.min, Math.min(root.max, Math.round((v - root.min) / s) * s + root.min))
    }

    Rectangle {
        id: track
        anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter }
        height: 6
        radius: 3
        color: Theme.colors.outline
    }
    Rectangle {
        anchors { left: track.left; verticalCenter: track.verticalCenter }
        width: Math.max(track.height, root._ratio(root._shown) * track.width)
        height: track.height
        radius: 3
        color: root.enabled ? Theme.colors.primary : Theme.widget.textColorDim
    }
    // The default.
    Rectangle {
        visible: !isNaN(root.origin)
        x: root._ratio(root.origin) * track.width - width / 2
        anchors.verticalCenter: track.verticalCenter
        width: 2; height: 12
        color: Theme.widget.textColorDim
    }
    Rectangle {
        x: root._ratio(root._shown) * (track.width - width)
        anchors.verticalCenter: track.verticalCenter
        width: 14; height: 14; radius: 7
        color: root.enabled ? Theme.widget.textColor : Theme.widget.textColorDim
    }

    Timer {
        id: throttle
        interval: 120
        onTriggered: root.moved(root._at)
    }

    MouseArea {
        anchors.fill: parent
        anchors.margins: -4
        enabled: root.enabled
        cursorShape: Qt.PointingHandCursor
        function _place(x: real): void {
            const v = root._snap(root.min + Math.max(0, Math.min(1, x / track.width)) * (root.max - root.min))
            if (v !== root._at) {
                root._at = v
                if (!throttle.running)
                    throttle.start()
            }
        }
        onPressed: mouse => {
            root._at = root.value
            root._dragging = true
            _place(mouse.x - 4)
        }
        onPositionChanged: mouse => { if (pressed) _place(mouse.x - 4) }
        onReleased: {
            throttle.stop()
            root._dragging = false
            root.released(root._at)
        }
        onWheel: wheel => {
            const by = (wheel.angleDelta.y > 0 ? 1 : -1) * Math.max(root.step, (root.max - root.min) / 50)
            const v = root._snap(root.value + by)
            root.released(v)
        }
    }
}
