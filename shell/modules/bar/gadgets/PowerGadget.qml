pragma ComponentBehavior: Bound

import QtQuick

import qs.themes
import qs.services
import qs.containers
import qs.modules.session

// PowerGadget — the session menu in the middle of the screen, at the right end; struck through while
// the host is kept awake
BarChip {
    id: powerChip
    content: Component {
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
