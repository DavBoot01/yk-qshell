pragma ComponentBehavior: Bound

import QtQuick

import qs.themes
import qs.services
import qs.containers

// PowerGadget — the session menu in the middle of the screen, at the right end; struck through while
// the host is kept awake. As glass has it (Theme.glass), a square tinted with the critical colour.
BarChip {
    id: powerChip
    content: Theme.glass.enabled ? powerChip._square : powerChip._glyph

    property Component _square: Component {
        Rectangle {
            readonly property color ink: SessionService.keepAwake ? Theme.colors.primary : Theme.widget.colorCritical
            implicitWidth: Theme.glass.groupHeight
            implicitHeight: Theme.glass.groupHeight
            radius: Theme.glass.radiusGroup
            color: Qt.rgba(ink.r, ink.g, ink.b, square.containsMouse ? 0.18 : 0.10)
            border.width: 1
            border.color: Qt.rgba(ink.r, ink.g, ink.b, 0.25)
            Text {
                anchors.centerIn: parent
                text: SessionService.keepAwake ? "󰅶" : "󰐥"
                color: parent.ink
                font.family: Theme.widget.fontFamily
                font.pixelSize: 17
            }
            MouseArea {
                id: square
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: SessionMenu.toggle(powerChip._resolvedScreen)
            }
        }
    }
    property Component _glyph: Component {
        Text {
            text: SessionService.keepAwake ? "󰅶" : "󰐥"
            color: SessionService.keepAwake ? Theme.colors.primary : Theme.widget.textColor
            font.family:    Theme.widget.fontFamily
            font.pixelSize: Theme.widget.fontSize
            MouseArea {
                anchors.fill: parent
                anchors.margins: -8
                cursorShape: Qt.PointingHandCursor
                onClicked: SessionMenu.toggle(powerChip._resolvedScreen)
            }
        }
    }
}
