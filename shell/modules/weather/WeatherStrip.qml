pragma ComponentBehavior: Bound

import QtQuick

import qs.themes
import qs.services

// WeatherStrip — the weather in a line of the clock page: now, with its words, the day's low and high,
// and the next days, each a glyph and its high; without a place, an invitation to choose one. A click
// opens the weather (WeatherMenu).
Item {
    id: root

    implicitHeight: column.implicitHeight
    visible: WeatherService.ready

    readonly property var c: WeatherService.current
    // Read from c itself, so a binding never sees available ahead of c
    readonly property bool _has: c !== null && c !== undefined && c.temperature !== undefined
    readonly property var today: WeatherService.daily.length > 0 ? WeatherService.daily[0] : null

    Column {
        id: column
        width: parent.width
        spacing: 6

        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 10
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: root._has ? WeatherService.glyph(root.c.kind, root.c.is_day) : "󰖐"
                color: Theme.colors.primary
                font.family: Theme.widget.fontFamily
                font.pixelSize: 26
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: root._has ? WeatherService.degrees(root.c.temperature) : ""
                color: Theme.widget.textColor
                font.family: Theme.widget.fontFamily
                font.pixelSize: 22
                font.bold: true
            }
            Column {
                anchors.verticalCenter: parent.verticalCenter
                Text {
                    text: WeatherService.place === null ? Translation.tr("Choose a place for the weather")
                        : root._has ? Translation.tr(root.c.text) + "  ·  " + WeatherService.place.name
                        : WeatherService.failure || Translation.tr("Reading the weather…")
                    color: Theme.widget.textColor
                    font.family: Theme.widget.fontFamily
                    font.pixelSize: Theme.widget.fontSizeSmall
                }
                Text {
                    visible: root.today !== null
                    text: root.today ? "↓ " + WeatherService.degrees(root.today.min) + "  ↑ " + WeatherService.degrees(root.today.max)
                        + (root.today.precipitation_probability ? "  ·  󰖗 " + root.today.precipitation_probability + "%" : "") : ""
                    color: Theme.widget.textColorDim
                    font.family: Theme.widget.fontFamily
                    font.pixelSize: Theme.widget.fontSizeSmall
                }
            }
        }

        Row {
            visible: WeatherService.daily.length > 1
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 14
            Repeater {
                model: WeatherService.daily.slice(1, 6)
                delegate: Column {
                    id: day
                    required property var modelData
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: new Date(day.modelData.at).toLocaleDateString(Qt.locale(), "ddd")
                        color: Theme.widget.textColorDim
                        font.family: Theme.widget.fontFamily
                        font.pixelSize: Theme.widget.fontSizeSmall - 1
                    }
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: WeatherService.glyph(day.modelData.kind, true)
                        color: Theme.widget.textColor
                        font.family: Theme.widget.fontFamily
                        font.pixelSize: 15
                    }
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: WeatherService.degrees(day.modelData.max)
                        color: Theme.widget.textColorDim
                        font.family: Theme.widget.fontFamily
                        font.pixelSize: Theme.widget.fontSizeSmall - 1
                    }
                }
            }
        }
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: WeatherMenu.open(WeatherMenu.focusedScreen(), WeatherService.place === null ? "place" : "now")
    }
}
