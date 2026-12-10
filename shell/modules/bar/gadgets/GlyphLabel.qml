pragma ComponentBehavior: Bound

import QtQuick

import qs.themes

// GlyphLabel — what most gadgets show: a glyph and, beside it, smaller, a figure or a word (a count, a
// time, a temperature); the figure only where there is one.
Row {
    id: root

    property string glyph: ""
    property color  glyphColor: Theme.widget.textColor
    property string text: ""
    property color  textColor: Theme.widget.textColorDim
    property bool   bold: false

    spacing: 4

    Text {
        anchors.verticalCenter: parent.verticalCenter
        text: root.glyph
        color: root.glyphColor
        font.family:    Theme.widget.fontFamily
        font.pixelSize: Theme.widget.fontSize
    }
    Text {
        anchors.verticalCenter: parent.verticalCenter
        visible: root.text !== ""
        text: root.text
        color: root.textColor
        font.family:    Theme.widget.fontFamily
        font.pixelSize: Theme.widget.fontSizeSmall
        font.bold: root.bold
    }
}
