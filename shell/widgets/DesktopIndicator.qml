pragma ComponentBehavior: Bound

import QtQuick

import qs.themes
import qs.services

// DesktopIndicator — the virtual desktops of hyprland-vdm, one square each.
//
// A single indicator for the whole session: every monitor switches desktop
// together, so the bar shows it once, not per screen. Each square carries the
// desktop's number (not its name). Reads VirtualDesktops directly.
//
// ── Visual states ─────────────────────────────────────────────────────────────
//   active    — filled with the accent colour, number in the background colour
//   occupied  — filled with the outline colour, number in the text colour
//   empty     — outline only, dim number, low opacity
//   hover     — hover background on the squares that are not active
//
// ── Unavailable ───────────────────────────────────────────────────────────────
//   Until a record arrives, or while Hyprland / hyprland-vdm is missing
//   (VirtualDesktops.available false), the indicator has no squares and no
//   size: nothing is shown. Bar.qml also hides the chip, so no empty slot.
//
// ── Interactions ──────────────────────────────────────────────────────────────
//   Left click  → VirtualDesktops.switchTo(index)
//   Right click → optionsRequested(index, square)  (the options bubble)
//   Wheel       → down: next(), up: prev() — as Hyprland's default
//                 mouse_down / mouse_up binds. One step per notch; a touchpad's
//                 fine scrolling is gathered into whole notches.
Item {
    id: root

    signal optionsRequested(int desktop, Item anchor)

    readonly property bool _shown: VirtualDesktops.available && VirtualDesktops.count > 0

    // Side of a square: the widget font with a little room around the digits.
    readonly property real _side: Theme.widget.fontSizeSmall + 7

    visible:        root._shown
    implicitWidth:  root._shown ? row.implicitWidth  : 0
    implicitHeight: root._shown ? row.implicitHeight : 0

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
            for (let i = 0; i < Math.abs(steps); ++i) {
                if (steps > 0)
                    VirtualDesktops.prev()
                else
                    VirtualDesktops.next()
            }
        }
    }

    Row {
        id: row
        spacing: 4
        anchors.centerIn: parent

        Repeater {
            model: VirtualDesktops.desktops

            // { index, name, windows, occupied, active }
            delegate: Item {
                id: square

                required property var modelData

                readonly property bool active:   modelData.active
                readonly property bool occupied: modelData.occupied

                implicitWidth:  root._side
                implicitHeight: root._side

                Rectangle {
                    anchors.fill: parent
                    radius: Math.min(Theme.rounding.button, width / 4)

                    color: square.active
                        ? Theme.colors.primary
                        : squareMouse.containsMouse
                            ? Theme.widget.hoverBackground
                            : square.occupied
                                ? Theme.colors.outline
                                : "transparent"

                    border.width: square.active ? 0 : 1
                    border.color: Theme.colors.outline

                    opacity: square.active   ? 1.0
                           : square.occupied ? 0.90
                           :                   0.55

                    Behavior on color   { ColorAnimation  { duration: Theme.animation.duration } }
                    Behavior on opacity { NumberAnimation { duration: Theme.animation.duration } }
                }

                Text {
                    anchors.centerIn: parent
                    text: square.modelData.index

                    color: square.active
                        ? Theme.colors.background
                        : square.occupied
                            ? Theme.widget.textColor
                            : Theme.widget.textColorDim
                    opacity: square.active || square.occupied ? 1.0 : 0.75

                    font.family:    Theme.widget.fontFamily
                    font.pixelSize: Theme.widget.fontSizeSmall
                    font.bold:      square.active

                    Behavior on color { ColorAnimation { duration: Theme.animation.duration } }
                }

                MouseArea {
                    id: squareMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    acceptedButtons: Qt.LeftButton | Qt.RightButton

                    onClicked: event => {
                        if (event.button === Qt.RightButton)
                            root.optionsRequested(square.modelData.index, square)
                        else
                            VirtualDesktops.switchTo(square.modelData.index)
                    }
                }
            }
        }
    }
}
