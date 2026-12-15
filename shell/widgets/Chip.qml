pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Shapes

import qs.themes

// Chip — a small glass button with a short text in the monospace font (Theme.glass): a workspace, a tag,
// the window in focus. In one of three modes:
//   "active"    what is in focus: chosen (Theme.glass.select*), bold, wider
//   "occupied"  holds something: a faint fill and border
//   "empty"     holds nothing: a dashed border, muted text
// It changes width as it changes mode. A click emits `clicked`, a right click `rightClicked`.
//
//   Chip { text: "3"; mode: "active"; onClicked: … }
Item {
    id: root

    property string text: ""
    property string mode: "occupied"
    // The width it takes when active and otherwise; at least as wide as its text.
    property real activeWidth: 44
    property real restWidth:   32
    // Its height, its text's size, and the room beside the text.
    property real chipHeight:  32
    property real fontSize:    13
    property real padding:     16

    signal clicked()
    signal rightClicked()

    readonly property bool _active: root.mode === "active"
    readonly property bool _empty:  root.mode === "empty"

    implicitHeight: root.chipHeight
    implicitWidth:  Math.max(root._active ? root.activeWidth : root.restWidth, label.implicitWidth + root.padding)

    Behavior on implicitWidth { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }

    // ── Fill and border ───────────────────────────────────────────────────────
    Rectangle {
        anchors.fill: parent
        radius: Theme.glass.radiusChip
        visible: !root._empty
        color: root._active ? Theme.glass.selectFill : Theme.glass.chipFill
        border.width: 1
        border.color: root._active ? Theme.glass.selectBorder : Theme.glass.chipBorder
    }
    // Empty: dashed (a Rectangle's border cannot be).
    Shape {
        anchors.fill: parent
        visible: root._empty
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            fillColor: "transparent"
            strokeColor: Theme.glass.chipDash
            strokeWidth: 1
            strokeStyle: ShapePath.DashLine
            dashPattern: [3, 2]
            PathRectangle {
                x: 0.5; y: 0.5
                width: root.width - 1; height: root.height - 1
                radius: Theme.glass.radiusChip
            }
        }
    }

    // Hover.
    Rectangle {
        anchors.fill: parent
        radius: Theme.glass.radiusChip
        color: Theme.widget.hoverBackground
        visible: mouse.containsMouse && !root._active
    }

    Text {
        id: label
        anchors.centerIn: parent
        text: root.text
        font.family: Theme.glass.mono
        font.pixelSize: root.fontSize
        font.weight: root._active ? Font.Bold : Font.Medium
        color: root._active ? Theme.glass.selectText
             : root._empty  ? Theme.glass.textMuted
             : Theme.glass.textSoft
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: event => event.button === Qt.RightButton ? root.rightClicked() : root.clicked()
    }
}
