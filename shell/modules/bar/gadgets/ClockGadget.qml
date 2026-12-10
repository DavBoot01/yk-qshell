pragma ComponentBehavior: Bound

import QtQuick

import qs.themes
import qs.services
import qs.containers
import qs.modules.bar
import qs.modules.clock

// ClockGadget — the time and the date, and what came unseen; a click opens the right panel at its calendar
// and notifications
BarChip {
    panelId:        "side-right"
    panelContentId: "clock"
    panelContent:   BarPanels.rightPanel
    content: Component {
        Row {
            spacing: 8
            DateTimeView {
                anchors.verticalCenter: parent.verticalCenter
                hours:   DateTime.hours
                minutes: DateTime.minutes
                seconds: DateTime.seconds
                date:    DateTime.date
            }
            // What came and is not seen yet; a struck bell under do-not-disturb.
            Text {
                anchors.verticalCenter: parent.verticalCenter
                visible: Notifications.unseen > 0 || Notifications.dnd
                text: Notifications.dnd ? "󰂛" : "󰂚 " + Notifications.unseen
                color: Notifications.dnd ? Theme.widget.textColorDim : Theme.colors.primary
                font.family: Theme.widget.fontFamily
                font.pixelSize: Theme.widget.fontSizeSmall
                font.bold: !Notifications.dnd
            }
        }
    }
}
