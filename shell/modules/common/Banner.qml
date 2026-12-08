import QtQuick

import qs.themes

// Banner — one line across a manager: what failed (`level` 2), what to heed (1), or what is so (0). Hidden
// while `text` is empty.
Rectangle {
    id: root

    property string text: ""
    property string glyph: root.level === 2 ? "󰀨" : root.level === 1 ? "󰀦" : "󰋽"
    property int level: 2

    readonly property color _ink: root.level === 2 ? Theme.widget.colorCritical
        : root.level === 1 ? Theme.widget.colorWarn : Theme.colors.primary

    visible: root.text !== ""
    implicitHeight: visible ? Math.max(30, line.implicitHeight + 12) : 0
    radius: Theme.rounding.button
    color: Qt.rgba(root._ink.r, root._ink.g, root._ink.b, 0.15)

    Text {
        id: line
        anchors { left: parent.left; leftMargin: 10; right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
        text: root.glyph + "  " + root.text
        color: root._ink
        font.family: Theme.widget.fontFamily
        font.pixelSize: Theme.widget.fontSizeSmall
        wrapMode: Text.WordWrap
        maximumLineCount: 3
        elide: Text.ElideRight
    }
}
