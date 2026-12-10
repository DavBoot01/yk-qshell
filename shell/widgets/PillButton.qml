pragma ComponentBehavior: Bound

import QtQuick

import qs.themes
import qs.services

// PillButton — a small button, as the managers and the pages have them: a glyph, a word, or both. `on` marks it
// as a switch that is on; `danger` colours what cannot be undone.
//
// Props: glyph, text (translated here), on, danger, enabled
// Emits: clicked()
Rectangle {
    id: root

    property string glyph: ""
    property string text:  ""
    property bool   on:     false
    property bool   danger: false

    signal clicked()

    readonly property color _ink: root.danger ? Theme.widget.colorCritical
        : root.on ? Theme.colors.primary : Theme.widget.textColor

    implicitWidth:  Math.max(28, row.implicitWidth + (root.text !== "" ? 20 : 12))
    implicitHeight: 26
    radius: Theme.rounding.button
    opacity: root.enabled ? 1 : 0.45
    color: root.on ? Qt.rgba(Theme.colors.primary.r, Theme.colors.primary.g, Theme.colors.primary.b, hover.containsMouse ? 0.28 : 0.18)
         : hover.containsMouse ? Theme.widget.activeBackground : Theme.widget.hoverBackground

    Behavior on color { ColorAnimation { duration: Theme.animation.duration } }

    Row {
        id: row
        anchors.centerIn: parent
        spacing: 6
        Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: root.glyph !== ""
            text: root.glyph
            color: root._ink
            font.family:    Theme.widget.fontFamily
            font.pixelSize: Theme.widget.fontSize
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: root.text !== ""
            text: Translation.tr(root.text)
            color: root._ink
            font.family:    Theme.widget.fontFamily
            font.pixelSize: Theme.widget.fontSizeSmall
        }
    }

    MouseArea {
        id: hover
        anchors.fill: parent
        hoverEnabled: true
        enabled: root.enabled
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
