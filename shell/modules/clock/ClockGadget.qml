pragma ComponentBehavior: Bound

import QtQuick

import qs.themes
import qs.services
import qs.containers

// ClockGadget — the time and the date, and what came unseen; a click opens the right panel at its calendar
// and notifications. As glass has it (Theme.glass), the bell always, in a square of its own, what came unseen
// a count on its corner.
BarChip {
    page: "clock"
    content: Component {
        Row {
            spacing: Theme.glass.enabled ? 12 : 8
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
                visible: !Theme.glass.enabled && (Notifications.unseen > 0 || Notifications.dnd)
                text: Notifications.dnd ? "󰂛" : "󰂚 " + Notifications.unseen
                color: Notifications.dnd ? Theme.widget.textColorDim : Theme.colors.primary
                font.family: Theme.widget.fontFamily
                font.pixelSize: Theme.widget.fontSizeSmall
                font.bold: !Notifications.dnd
            }
            Item {
                anchors.verticalCenter: parent.verticalCenter
                visible: Theme.glass.enabled
                width: Theme.glass.groupHeight
                height: Theme.glass.groupHeight
                Text {
                    anchors.centerIn: parent
                    text: Notifications.dnd ? "󰂛" : "󰂚"
                    color: Notifications.dnd ? Theme.widget.textColorDim : Theme.glass.textSoft
                    font.family: Theme.widget.fontFamily
                    font.pixelSize: 18
                }
                Rectangle {
                    visible: Notifications.unseen > 0 && !Notifications.dnd
                    anchors { right: parent.right; top: parent.top; rightMargin: 1; topMargin: 2 }
                    width: Math.max(16, count.implicitWidth + 8)
                    height: 16
                    radius: 8
                    color: Theme.colors.primary
                    Text {
                        id: count
                        anchors.centerIn: parent
                        text: Notifications.unseen > 99 ? "99+" : Notifications.unseen
                        color: Theme.glass.onAccent
                        font.family: Theme.glass.mono
                        font.pixelSize: 10
                        font.bold: true
                    }
                }
            }
        }
    }
}
