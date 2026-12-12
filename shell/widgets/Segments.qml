pragma ComponentBehavior: Bound

import QtQuick

import qs.themes
import qs.services

// Segments — a choice among a few, side by side, small: the camera bubble's delays and encoders, the
// processes' time span.
//
// As glass has it (Theme.glass), the one chosen is filled with the accent.
//
// Props: options [{id, label, enabled?}] (labels translated here), current
// Emits: chosen(id)
Row {
    id: root

    property var options: []
    property var current
    signal chosen(var id)

    spacing: 2

    Repeater {
        model: root.options
        delegate: Rectangle {
            id: seg
            required property var modelData
            readonly property bool _on: seg.modelData.id === root.current
            readonly property bool _enabled: seg.modelData.enabled !== false
            width: Math.max(26, label.implicitWidth + 12)
            height: 22
            radius: Theme.rounding.button
            opacity: seg._enabled ? 1 : 0.35
            color: seg._on && Theme.glass.enabled ? Theme.colors.primary
                 : seg._on ? Qt.rgba(Theme.colors.primary.r, Theme.colors.primary.g, Theme.colors.primary.b, 0.22)
                 : area.containsMouse && seg._enabled ? Theme.widget.activeBackground : Theme.widget.hoverBackground
            Text {
                id: label
                anchors.centerIn: parent
                text: Translation.tr(seg.modelData.label)
                color: seg._on && Theme.glass.enabled ? Theme.glass.onAccent
                     : seg._on ? Theme.colors.primary : Theme.widget.textColor
                font.family: Theme.widget.fontFamily
                font.pixelSize: Theme.widget.fontSizeSmall - 1
                font.bold: seg._on
            }
            MouseArea {
                id: area
                anchors.fill: parent
                hoverEnabled: true
                enabled: seg._enabled
                cursorShape: Qt.PointingHandCursor
                onClicked: root.chosen(seg.modelData.id)
            }
        }
    }
}
