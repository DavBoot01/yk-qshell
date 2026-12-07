pragma ComponentBehavior: Bound

import QtQuick

import qs.themes

// MuteButton — a small round button that mutes or unmutes: a speaker, or a microphone for an input,
// crossed out and tinted while muted.
//
// Props: muted, input
// Emits: toggled()
Rectangle {
    id: root

    property bool muted: false
    property bool input: false

    signal toggled()

    width: 28; height: 26
    radius: Theme.rounding.button
    color: root.muted
        ? Qt.rgba(Theme.widget.colorWarn.r, Theme.widget.colorWarn.g, Theme.widget.colorWarn.b, 0.18)
        : hover.containsMouse ? Theme.widget.activeBackground : "transparent"

    Behavior on color { ColorAnimation { duration: Theme.animation.duration } }

    Text {
        anchors.centerIn: parent
        text: root.input ? (root.muted ? "󰍭" : "󰍬") : (root.muted ? "󰖁" : "󰕾")
        color: root.muted ? Theme.widget.colorWarn : Theme.widget.textColorDim
        font.family:    Theme.widget.fontFamily
        font.pixelSize: Theme.widget.fontSize
    }

    MouseArea {
        id: hover
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.toggled()
    }
}
