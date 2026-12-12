pragma ComponentBehavior: Bound

import QtQuick

import qs.themes
import qs.widgets

// ControlButton — a square button of the control centre: a glyph, sunk into the glass (Well). `lit` tints it
// with `ink` (on, or waiting for a second click); `danger` rims it with the critical colour always.
Item {
    id: root

    property string glyph: ""
    property bool lit: false
    property bool danger: false
    property bool available: true
    property color ink: root.danger ? Theme.widget.colorCritical : Theme.colors.primary
    property real radius: 14

    signal clicked()

    implicitWidth: 48
    implicitHeight: 48
    opacity: root.available ? 1 : 0.4

    Well {
        anchors.fill: parent
        visible: Theme.glass.enabled && !root.lit && !root.danger
        radius: root.radius
    }
    Rectangle {
        anchors.fill: parent
        radius: root.radius
        visible: root.lit || root.danger || !Theme.glass.enabled
        color: root.lit || root.danger ? Qt.rgba(root.ink.r, root.ink.g, root.ink.b, root.lit ? 0.22 : 0.10)
             : Theme.widget.subtleBackground
        border.width: root.lit || root.danger ? 1 : 0
        border.color: Qt.rgba(root.ink.r, root.ink.g, root.ink.b, root.lit ? 0.6 : 0.25)
        Behavior on color { ColorAnimation { duration: Theme.animation.duration } }
    }
    Rectangle {
        anchors.fill: parent
        radius: root.radius
        color: Theme.widget.hoverBackground
        visible: mouse.containsMouse && root.available
    }
    Text {
        anchors.centerIn: parent
        text: root.glyph
        color: root.lit || root.danger ? root.ink : (Theme.glass.enabled ? Theme.glass.textSoft : Theme.widget.textColor)
        font.family: Theme.widget.fontFamily
        font.pixelSize: 18
    }
    MouseArea {
        id: mouse
        anchors.fill: parent
        enabled: root.available
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
