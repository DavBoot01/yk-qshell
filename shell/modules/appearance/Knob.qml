pragma ComponentBehavior: Bound

import QtQuick

import qs.themes

// Knob — a small button with a short text, in the Appearance section: a step down or up, a figure to put back.
//
//   Knob { text: "+"; live: n < max; onHit: … }      `chosen`: its text in the accent
Rectangle {
    id: knob
    property string text
    property bool live: true
    property bool chosen: false
    signal hit()
    width: 28
    height: 28
    radius: Theme.rounding.button
    opacity: knob.live ? 1 : 0.35
    color: area.containsMouse && knob.live ? Theme.widget.activeBackground : Theme.widget.hoverBackground
    Text {
        anchors.centerIn: parent
        text: knob.text
        color: knob.chosen ? Theme.colors.primary : Theme.widget.textColor
        font.family: Theme.glass.enabled ? Theme.glass.sans : Theme.widget.fontFamily
        font.pixelSize: Theme.widget.fontSize
        font.bold: knob.chosen
    }
    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        enabled: knob.live
        cursorShape: Qt.PointingHandCursor
        onClicked: knob.hit()
    }
}
