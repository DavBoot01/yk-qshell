pragma ComponentBehavior: Bound

import QtQuick

import qs.themes
import qs.services

// PillButton — a small button, as the managers and the pages have them: a glyph, a word, or both. `on` marks it
// as a switch that is on; `danger` colours what cannot be undone.
//
// As glass has it (Theme.glass): sunk into the glass with a thin border; on, the accent's tint and border;
// danger, the critical colour's.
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

    readonly property bool _glass: Theme.glass.enabled
    // The colour it is tinted with, on or dangerous.
    readonly property color _tint: root.danger ? Theme.widget.colorCritical : Theme.colors.primary
    readonly property bool _tinted: root.on || root.danger

    readonly property color _ink: root.danger ? Theme.widget.colorCritical
        : root.on ? (root._glass ? Qt.lighter(Theme.colors.primary, 1.3) : Theme.colors.primary)
        : root._glass ? Theme.glass.textSoft : Theme.widget.textColor

    implicitWidth:  Math.max(28, row.implicitWidth + (root.text !== "" ? (root._glass ? 24 : 20) : 12))
    implicitHeight: root._glass ? 30 : 26
    radius: root._glass ? 10 : Theme.rounding.button
    opacity: root.enabled ? 1 : 0.45
    color: root._glass
        ? (root._tinted ? Qt.rgba(root._tint.r, root._tint.g, root._tint.b, hover.containsMouse ? 0.22 : 0.14)
           : hover.containsMouse ? Theme.widget.hoverBackground : Theme.widget.subtleBackground)
        : root.on ? Qt.rgba(Theme.colors.primary.r, Theme.colors.primary.g, Theme.colors.primary.b, hover.containsMouse ? 0.28 : 0.18)
        : hover.containsMouse ? Theme.widget.activeBackground : Theme.widget.hoverBackground
    border.width: root._glass ? 1 : 0
    border.color: root._tinted ? Qt.rgba(root._tint.r, root._tint.g, root._tint.b, 0.35) : Theme.glass.wellBorder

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
            font.bold: root._glass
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
