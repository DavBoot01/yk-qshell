pragma ComponentBehavior: Bound

import QtQuick

import qs.themes

// ClipboardWidget — the clipboard's history in a bar chip: a glyph alone, to keep the bar short; struck
// through and dimmed while the history is paused. Hidden where the Plugin follows no clipboard.
// Presentational: values are bound by the parent.
Item {
    id: root

    property bool available: false
    property bool paused:    false

    visible: root.available
    implicitWidth:  visible ? glyph.implicitWidth : 0
    implicitHeight: glyph.implicitHeight

    Text {
        id: glyph
        anchors.centerIn: parent
        text: root.paused ? "󰅛" : "󰅍"
        color: root.paused ? Theme.widget.textColorDim : Theme.widget.textColor
        font.family:    Theme.widget.fontFamily
        font.pixelSize: Theme.widget.fontSize

        Behavior on color { ColorAnimation { duration: Theme.animation.duration } }
    }
}
