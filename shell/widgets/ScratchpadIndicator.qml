pragma ComponentBehavior: Bound

import QtQuick

import qs.themes

// ScratchpadIndicator — the scratchpads of hyprland-vdm (0.10), one pill each, for the current desktop.
//
// Every desktop has each scratchpad declared with vdm.scratchpad; the pills are those of the desktop shown,
// and say whether each is open on a monitor or holds windows. Given them (`scratchpads`); what is done with
// a click it tells (toggle, moveWindow).
//
// ── Visual states ─────────────────────────────────────────────────────────────
//   open      — filled with the accent colour: the scratchpad shows on a monitor
//   held      — filled with the outline colour: it holds windows, dismissed
//   empty     — outline only, dim: summoning it runs its command
//   hover     — hover background on the pills that are not open
//
// ── Unavailable ───────────────────────────────────────────────────────────────
//   With no scratchpad declared, or hyprland-vdm before 0.10, there are no pills and no size; Bar.qml
//   hides the chip.
//
// ── Interactions ──────────────────────────────────────────────────────────────
//   Left click  → toggle(name): summon it on the focused monitor, or dismiss it
//   Right click → moveWindow(name): put the focused window into it, or take it back out when it is in it
Item {
    id: root

    // { name, open, windows } each: open, shown on a monitor; windows, how many it holds.
    property var scratchpads: []

    signal toggle(string name)
    signal moveWindow(string name)

    readonly property bool _shown: root.scratchpads.length > 0
    readonly property real _height: Theme.widget.fontSizeSmall + 7

    visible:        root._shown
    implicitWidth:  root._shown ? row.implicitWidth  : 0
    implicitHeight: root._shown ? row.implicitHeight : 0

    Row {
        id: row
        spacing: 4
        anchors.centerIn: parent

        Repeater {
            model: root.scratchpads

            delegate: Item {
                id: pill

                required property var modelData

                readonly property bool open: pill.modelData.open
                readonly property bool held: pill.modelData.windows > 0

                implicitWidth:  label.implicitWidth + 12
                implicitHeight: root._height

                Rectangle {
                    anchors.fill: parent
                    radius: height / 2

                    color: pill.open
                        ? Theme.colors.primary
                        : pillMouse.containsMouse
                            ? Theme.widget.hoverBackground
                            : pill.held
                                ? Theme.colors.outline
                                : "transparent"

                    border.width: pill.open ? 0 : 1
                    border.color: Theme.colors.outline

                    opacity: pill.open ? 1.0 : pill.held ? 0.90 : 0.55

                    Behavior on color   { ColorAnimation  { duration: Theme.animation.duration } }
                    Behavior on opacity { NumberAnimation { duration: Theme.animation.duration } }
                }

                Text {
                    id: label
                    anchors.centerIn: parent
                    text: pill.modelData.name

                    color: pill.open
                        ? Theme.colors.background
                        : pill.held
                            ? Theme.widget.textColor
                            : Theme.widget.textColorDim
                    opacity: pill.open || pill.held ? 1.0 : 0.75

                    font.family:    Theme.widget.fontFamily
                    font.pixelSize: Theme.widget.fontSizeSmall
                    font.bold:      pill.open

                    Behavior on color { ColorAnimation { duration: Theme.animation.duration } }
                }

                MouseArea {
                    id: pillMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    acceptedButtons: Qt.LeftButton | Qt.RightButton

                    onClicked: event => {
                        if (event.button === Qt.RightButton)
                            root.moveWindow(pill.modelData.name)
                        else
                            root.toggle(pill.modelData.name)
                    }
                }
            }
        }
    }
}
