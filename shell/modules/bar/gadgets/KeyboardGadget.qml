pragma ComponentBehavior: Bound

import QtQuick

import qs.themes
import qs.services
import qs.containers
import qs.modules.display

// KeyboardGadget — the layout in use, where there are more than one: a click goes to the next, the
// wheel back and forth
BarChip {
    content: Component {
        Text {
            text: "󰌌 " + KeyboardService.short
            color: Theme.widget.textColor
            font.family:    Theme.widget.fontFamily
            font.pixelSize: Theme.widget.fontSizeSmall
            font.bold: true
            MouseArea {
                anchors.fill: parent
                anchors.margins: -8
                cursorShape: Qt.PointingHandCursor
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                onClicked: mouse => mouse.button === Qt.RightButton
                    ? DisplayMenu.open(DisplayMenu.focusedScreen(), "keyboard") : KeyboardService.next()
                onWheel: wheel => wheel.angleDelta.y > 0 ? KeyboardService.previous() : KeyboardService.next()
            }
        }
    }
}
