pragma ComponentBehavior: Bound

import QtQuick

import qs.themes
import qs.widgets

// DesktopIndicator — the virtual desktops of hyprland-vdm, one square each.
//
// A single indicator for the whole session: every monitor switches desktop
// together, so the bar shows it once, not per screen. Each square carries the
// desktop's number (not its name). Given the desktops (`desktops`, VirtualDesktops' records); what is
// done with a click or the wheel it tells (switchTo, step, optionsRequested).
//
// At most `perRow` in a row (0: all in one), the rest in the rows below: with more than one row the
// squares shrink, so that the rows fit the bar's height (`room`).
//
// ── Visual states ─────────────────────────────────────────────────────────────
//   active    — filled with the accent colour, number in the background colour
//   occupied  — filled with the outline colour, number in the text colour
//   empty     — outline only, dim number, low opacity
//   hover     — hover background on the squares that are not active
//
// ── Unavailable ───────────────────────────────────────────────────────────────
//   With no desktops (`desktops` empty: no record yet, or no Hyprland or
//   hyprland-vdm), the indicator has no squares and no size: nothing is
//   shown. Bar.qml also hides the chip, so no empty slot.
//
// ── Interactions ──────────────────────────────────────────────────────────────
//   Left click  → switchTo(index)
//   Right click → optionsRequested(index, square)  (the options bubble)
//   Wheel       → step(+1) down, step(-1) up — as Hyprland's default
//                 mouse_down / mouse_up binds. One step per notch; a touchpad's
//                 fine scrolling is gathered into whole notches.
Item {
    id: root

    // { index, name, windows, occupied, active } each.
    property var desktops: []
    // The squares in a row; 0, all of them.
    property int perRow: 0
    // The height the rows have between them.
    property real room: Theme.glass.enabled ? Theme.glass.groupHeight + 4 : Theme.sizes.barHeight - 8

    signal switchTo(int desktop)
    // +1 the next desktop, -1 the one before.
    signal step(int by)
    signal optionsRequested(int desktop, Item anchor)

    readonly property bool _shown: root.desktops.length > 0

    readonly property int _columns: root.perRow > 0 ? Math.min(root.perRow, root.desktops.length) : Math.max(1, root.desktops.length)
    readonly property int _rows: Math.max(1, Math.ceil(root.desktops.length / root._columns))
    readonly property real _gap: root._rows > 1 ? 3 : Theme.glass.enabled ? 6 : 4
    // A square's height: as it is in one row, else the rows' share of the room.
    readonly property real _cell: root._rows > 1
        ? Math.floor((root.room - (root._rows - 1) * root._gap) / root._rows)
        : (Theme.glass.enabled ? 32 : Theme.widget.fontSizeSmall + 7)
    readonly property bool _compact: root._rows > 1

    // Side of a square: the widget font with a little room around the digits.
    readonly property real _side: root._compact ? root._cell : Theme.widget.fontSizeSmall + 7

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
            for (let i = 0; i < Math.abs(steps); ++i)
                root.step(steps > 0 ? -1 : 1)
        }
    }

    Grid {
        id: row
        columns: root._columns
        rowSpacing: root._gap
        columnSpacing: root._gap
        anchors.centerIn: parent

        Repeater {
            model: root.desktops

            delegate: Item {
                id: square

                required property var modelData

                readonly property bool active:   modelData.active
                readonly property bool occupied: modelData.occupied

                implicitWidth:  Theme.glass.enabled ? chip.implicitWidth  : root._side
                implicitHeight: Theme.glass.enabled ? chip.implicitHeight : root._side

                // Glass (Theme.glass): a chip, active, holding windows or empty.
                Chip {
                    id: chip
                    anchors.fill: parent
                    visible: Theme.glass.enabled
                    text: square.modelData.index
                    mode: square.active ? "active" : square.occupied ? "occupied" : "empty"
                    chipHeight: root._cell
                    fontSize: root._compact ? Math.max(8, Math.round(root._cell * 0.55)) : 13
                    padding: root._compact ? 8 : 16
                    activeWidth: root._compact ? Math.round(root._cell * 1.6) : 44
                    restWidth: root._compact ? Math.round(root._cell * 1.25) : 32
                    onClicked: root.switchTo(square.modelData.index)
                    onRightClicked: root.optionsRequested(square.modelData.index, square)
                }

                Rectangle {
                    visible: !Theme.glass.enabled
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
                    visible: !Theme.glass.enabled
                    anchors.centerIn: parent
                    text: square.modelData.index

                    color: square.active
                        ? Theme.colors.background
                        : square.occupied
                            ? Theme.widget.textColor
                            : Theme.widget.textColorDim
                    opacity: square.active || square.occupied ? 1.0 : 0.75

                    font.family:    Theme.widget.fontFamily
                    font.pixelSize: root._compact ? Math.max(8, Math.round(root._cell * 0.6)) : Theme.widget.fontSizeSmall
                    font.bold:      square.active

                    Behavior on color { ColorAnimation { duration: Theme.animation.duration } }
                }

                MouseArea {
                    id: squareMouse
                    enabled: !Theme.glass.enabled
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    acceptedButtons: Qt.LeftButton | Qt.RightButton

                    onClicked: event => {
                        if (event.button === Qt.RightButton)
                            root.optionsRequested(square.modelData.index, square)
                        else
                            root.switchTo(square.modelData.index)
                    }
                }
            }
        }
    }
}
