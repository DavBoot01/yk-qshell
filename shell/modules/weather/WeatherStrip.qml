pragma ComponentBehavior: Bound

import QtQuick

import qs.themes
import qs.services

// WeatherStrip — the weather in a line of the clock page: now, with its words, the day's low and high,
// and the next days, each a glyph and its high; without a place, an invitation to choose one. A click
// opens the weather (WeatherMenu).
//
// As glass has it (Theme.glass): now to the left, its degrees large, the low in cyan and the high warm; the
// next days as tiles across the width.
Item {
    id: root

    implicitHeight: column.implicitHeight
    visible: WeatherService.ready

    readonly property var c: WeatherService.current
    // Read from c itself, so a binding never sees available ahead of c
    readonly property bool _has: c !== null && c !== undefined && c.temperature !== undefined
    readonly property var today: WeatherService.daily.length > 0 ? WeatherService.daily[0] : null

    readonly property bool _glass: Theme.glass.enabled

    Column {
        id: column
        width: parent.width
        spacing: root._glass ? 14 : 6

        Row {
            anchors.horizontalCenter: root._glass ? undefined : parent.horizontalCenter
            spacing: root._glass ? 14 : 10
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: root._has ? WeatherService.glyph(root.c.kind, root.c.is_day) : "󰖐"
                color: root._glass ? Theme.widget.colorWarn : Theme.colors.primary
                font.family: Theme.widget.fontFamily
                font.pixelSize: root._glass ? 32 : 26
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: root._has ? WeatherService.degrees(root.c.temperature) : ""
                color: Theme.widget.textColor
                font.family: root._glass ? Theme.glass.mono : Theme.widget.fontFamily
                font.pixelSize: root._glass ? 32 : 22
                font.bold: true
            }
            Column {
                anchors.verticalCenter: parent.verticalCenter
                spacing: root._glass ? 3 : 0
                Text {
                    text: WeatherService.place === null ? Translation.tr("Choose a place for the weather")
                        : root._has ? Translation.tr(root.c.text) + "  ·  " + WeatherService.place.name
                        : WeatherService.failure || Translation.tr("Reading the weather…")
                    color: Theme.widget.textColor
                    font.family: root._glass ? Theme.glass.sans : Theme.widget.fontFamily
                    font.pixelSize: root._glass ? Theme.widget.fontSize : Theme.widget.fontSizeSmall
                    font.weight: root._glass ? Font.DemiBold : Font.Normal
                }
                Text {
                    visible: root.today !== null
                    textFormat: root._glass ? Text.StyledText : Text.PlainText
                    text: {
                        if (!root.today)
                            return ""
                        const low = "↓ " + WeatherService.degrees(root.today.min)
                        const high = "↑ " + WeatherService.degrees(root.today.max)
                        const rain = root.today.precipitation_probability ? "  ·  󰖗 " + root.today.precipitation_probability + "%" : ""
                        if (!root._glass)
                            return low + "  " + high + rain
                        return "<font color=\"" + Theme.glass.cyan + "\">" + low + "</font>&nbsp;&nbsp;&nbsp;<font color=\""
                            + Theme.glass.hot + "\">" + high + "</font>" + rain
                    }
                    color: Theme.widget.textColorDim
                    font.family: root._glass ? Theme.glass.mono : Theme.widget.fontFamily
                    font.pixelSize: Theme.widget.fontSizeSmall
                }
            }
        }

        Row {
            id: days
            visible: WeatherService.daily.length > 1
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: root._glass ? 6 : 14
            readonly property int _count: Math.min(5, Math.max(1, WeatherService.daily.length - 1))
            Repeater {
                model: WeatherService.daily.slice(1, 6)
                delegate: Item {
                    id: day
                    required property var modelData
                    // Glass: a tile, a fifth of the width.
                    width: root._glass ? (column.width - days.spacing * (days._count - 1)) / days._count : stack.implicitWidth
                    height: stack.implicitHeight + (root._glass ? 16 : 0)
                    Rectangle {
                        anchors.fill: parent
                        visible: root._glass
                        radius: 12
                        color: Theme.widget.hoverBackground
                        opacity: 0.5
                    }
                    Column {
                        id: stack
                        anchors.centerIn: parent
                        spacing: root._glass ? 4 : 0
                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: new Date(day.modelData.at).toLocaleDateString(Qt.locale(), "ddd")
                            color: Theme.widget.textColorDim
                            font.family: Theme.widget.fontFamily
                            font.pixelSize: Theme.widget.fontSizeSmall - 1
                            font.bold: root._glass
                        }
                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: WeatherService.glyph(day.modelData.kind, true)
                            color: root._glass ? Theme.glass.cyan : Theme.widget.textColor
                            font.family: Theme.widget.fontFamily
                            font.pixelSize: root._glass ? 18 : 15
                        }
                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: WeatherService.degrees(day.modelData.max)
                            color: root._glass ? Theme.widget.textColor : Theme.widget.textColorDim
                            font.family: root._glass ? Theme.glass.mono : Theme.widget.fontFamily
                            font.pixelSize: Theme.widget.fontSizeSmall - (root._glass ? 0 : 1)
                            font.bold: root._glass
                        }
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
