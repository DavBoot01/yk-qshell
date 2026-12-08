pragma ComponentBehavior: Bound

import QtQuick

import qs.themes
import qs.services

// Choice — one among many, in a line that opens under itself into the list: the camera bubble's camera
// and sound source. Taking little room shut, it pushes what is below it while open.
//
// Props: options [{id, label, enabled?}], current, glyph, placeholder (translated here)
// Emits: chosen(id)
Column {
    id: root

    property var options: []
    property var current
    property string glyph: ""
    property string placeholder: ""
    property bool open: false
    signal chosen(var id)

    readonly property var _current: root.options.find(o => o.id === root.current) ?? null

    spacing: 2

    Rectangle {
        width: parent.width
        height: 24
        radius: Theme.rounding.button
        color: head.containsMouse || root.open ? Theme.widget.activeBackground : Theme.widget.hoverBackground
        Text {
            id: glyphText
            anchors { left: parent.left; leftMargin: 8; verticalCenter: parent.verticalCenter }
            visible: root.glyph !== ""
            text: root.glyph
            color: Theme.widget.textColorDim
            font.family: Theme.widget.fontFamily
            font.pixelSize: Theme.widget.fontSizeSmall
        }
        Text {
            anchors { left: glyphText.visible ? glyphText.right : parent.left; leftMargin: 8; right: arrow.left; rightMargin: 6; verticalCenter: parent.verticalCenter }
            text: root._current ? root._current.label : Translation.tr(root.placeholder)
            color: Theme.widget.textColor
            font.family: Theme.widget.fontFamily
            font.pixelSize: Theme.widget.fontSizeSmall - 1
            elide: Text.ElideRight
        }
        Text {
            id: arrow
            anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
            text: root.open ? "󰅃" : "󰅀"
            color: Theme.widget.textColorDim
            font.family: Theme.widget.fontFamily
            font.pixelSize: Theme.widget.fontSizeSmall
        }
        MouseArea {
            id: head
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.open = !root.open
        }
    }

    Repeater {
        model: root.open ? root.options : []
        delegate: Rectangle {
            id: item
            required property var modelData
            readonly property bool _on: item.modelData.id === root.current
            readonly property bool _enabled: item.modelData.enabled !== false
            width: root.width
            height: 22
            radius: Theme.rounding.button
            opacity: item._enabled ? 1 : 0.4
            color: item._on ? Qt.rgba(Theme.colors.primary.r, Theme.colors.primary.g, Theme.colors.primary.b, 0.18)
                 : area.containsMouse && item._enabled ? Theme.widget.hoverBackground : "transparent"
            Text {
                anchors { left: parent.left; leftMargin: 26; right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
                text: item.modelData.label
                color: item._on ? Theme.colors.primary : Theme.widget.textColor
                font.family: Theme.widget.fontFamily
                font.pixelSize: Theme.widget.fontSizeSmall - 1
                elide: Text.ElideRight
            }
            MouseArea {
                id: area
                anchors.fill: parent
                hoverEnabled: true
                enabled: item._enabled
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    root.open = false
                    root.chosen(item.modelData.id)
                }
            }
        }
    }
}
