pragma ComponentBehavior: Bound

import QtQuick

import qs.themes
import qs.services

// ChoiceList — one choice among a few, opened in place: a line with the current one, which a click opens to
// the others, pushing what is below. What cannot be had now (`available: false`) is marked, and may still be
// chosen, as pavucontrol lets it be; what cannot be chosen at all (`enabled: false`) is dimmed.
//
// Props: label (what is chosen: "Port", "Profile"; translated here; "" for none), glyph (before the current
//        one, where there is no label), options ([{key, text, available, enabled}]), current (the key of the
//        one chosen), empty (the text when none is)
// Emits: chosen(key)
Column {
    id: root

    property string label:   ""
    property string glyph:   ""
    property var    options: []
    property var    current: null
    property string empty:   ""

    signal chosen(var key)

    property bool open: false

    readonly property var _current: root.options.find(o => o.key === root.current) ?? null
    readonly property bool _choosable: root.options.length > 1
        || (root.options.length === 1 && root._current === null)

    spacing: 2

    function _text(o: var): string {
        return o.text + (o.available === false ? "  ·  " + Translation.tr("unavailable") : "")
    }

    Rectangle {
        width:  root.width
        height: 26
        radius: Theme.rounding.button
        color: hover.containsMouse || root.open ? Theme.widget.hoverBackground : "transparent"

        Text {
            id: caption
            anchors { left: parent.left; leftMargin: 6; verticalCenter: parent.verticalCenter }
            visible: root.label !== "" || root.glyph !== ""
            text: root.label !== "" ? Translation.tr(root.label) : root.glyph
            color: Theme.widget.textColorDim
            font.family:    Theme.widget.fontFamily
            font.pixelSize: Theme.widget.fontSizeSmall
        }
        Text {
            anchors {
                left: caption.visible ? caption.right : parent.left; leftMargin: caption.visible ? 8 : 6
                right: chevron.left; rightMargin: 6; verticalCenter: parent.verticalCenter
            }
            text: root._current ? root._text(root._current) : root.empty
            color: root.label !== "" || root.glyph !== "" ? Theme.widget.textColor : Theme.widget.textColorDim
            font.family:    Theme.widget.fontFamily
            font.pixelSize: Theme.widget.fontSizeSmall
            elide: Text.ElideRight
        }
        Text {
            id: chevron
            anchors { right: parent.right; rightMargin: 6; verticalCenter: parent.verticalCenter }
            visible: root._choosable
            text: root.open ? "󰅃" : "󰅀"
            color: Theme.widget.textColorDim
            font.family:    Theme.widget.fontFamily
            font.pixelSize: Theme.widget.fontSizeSmall
        }
        MouseArea {
            id: hover
            anchors.fill: parent
            hoverEnabled: true
            enabled: root._choosable
            cursorShape: Qt.PointingHandCursor
            onClicked: root.open = !root.open
        }
    }

    Repeater {
        model: root.open ? root.options.filter(o => o.key !== root.current) : []
        delegate: Rectangle {
            id: option
            required property var modelData
            readonly property bool _enabled: option.modelData.enabled !== false
            width:  root.width
            opacity: option._enabled ? 1 : 0.4
            height: 26
            radius: Theme.rounding.button
            color: optionHover.containsMouse && option._enabled ? Theme.widget.activeBackground : "transparent"

            Text {
                anchors { left: parent.left; leftMargin: 18; right: parent.right; rightMargin: 6; verticalCenter: parent.verticalCenter }
                text: root._text(option.modelData)
                color: option.modelData.available === false ? Theme.widget.textColorDim : Theme.widget.textColor
                font.family:    Theme.widget.fontFamily
                font.pixelSize: Theme.widget.fontSizeSmall
                elide: Text.ElideRight
            }
            MouseArea {
                id: optionHover
                anchors.fill: parent
                hoverEnabled: true
                enabled: option._enabled
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    root.open = false
                    root.chosen(option.modelData.key)
                }
            }
        }
    }
}
