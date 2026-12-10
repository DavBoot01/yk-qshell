pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls.Basic as QC

import qs.themes
import qs.services
import qs.widgets

// WeatherPanel — the weather, in the middle of the screen (WeatherMenu, contentId "weather"), in two views:
//
//   Now    the weather now — how warm, how it feels, the wind, the humidity —, the next 24 hours, and the
//          next 7 days with their low, high, chance of rain, sunrise and sunset
//   Place  the place, looked for by its name, and Celsius or Fahrenheit
//
// Everything comes from WeatherService, from the Plugin weather (Open-Meteo). Tab and Shift+Tab turn the
// view; Esc closes.
FocusScope {
    id: root

    // Done here (a choice made, an action that leaves): whoever shows it closes it.
    signal done()
    focus: true

    readonly property real preferredWidth: 720
    readonly property real preferredHeight: 600

    readonly property var c: WeatherService.current
    // Read from c itself, so a binding never sees available ahead of c
    readonly property bool _has: c !== null && c !== undefined && c.temperature !== undefined
    property var _found: []
    property bool _looking: false

    readonly property var _views: [
        { "id": "now", "icon": "󰖐", "label": "Now" },
        { "id": "place", "icon": "󰍎", "label": "Place" }
    ]

    function _time(ms: real): string { return ms ? Qt.formatTime(new Date(ms), "HH:mm") : "–" }

    Keys.onPressed: event => {
        if (event.key === Qt.Key_Tab) WeatherMenu.view = tabs.turned(1)
        else if (event.key === Qt.Key_Backtab) WeatherMenu.view = tabs.turned(-1)
        else if (event.key === Qt.Key_Escape) root.done()
        else return
        event.accepted = true
    }

    ViewTabs {
        id: tabs
        anchors { top: parent.top; horizontalCenter: parent.horizontalCenter }
        views: root._views
        current: WeatherMenu.view
        onChosen: id => WeatherMenu.view = id
    }

    Banner {
        id: banner
        anchors { top: tabs.bottom; topMargin: 10; left: parent.left; right: parent.right }
        level: 2
        text: WeatherService.lastError || (WeatherService.place !== null ? WeatherService.failure : "")
    }

    // ── Now ───────────────────────────────────────────────────────────────────
    QC.ScrollView {
        id: scroll
        visible: WeatherMenu.view === "now"
        anchors { top: banner.bottom; topMargin: 10; left: parent.left; right: parent.right; bottom: parent.bottom }
        clip: true
        QC.ScrollBar.horizontal.policy: QC.ScrollBar.AlwaysOff

        Column {
            id: now
            width: scroll.availableWidth - 10
            spacing: 14

            Text {
                visible: WeatherService.place === null
                width: now.width
                horizontalAlignment: Text.AlignHCenter
                topPadding: 60
                text: Translation.tr("No place is chosen: look for one under Place")
                color: Theme.widget.textColorDim
                font.family: Theme.widget.fontFamily
                font.pixelSize: Theme.widget.fontSize
            }

            Row {
                visible: root._has
                spacing: 20
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: root._has ? WeatherService.glyph(root.c.kind, root.c.is_day) : ""
                    color: Theme.colors.primary
                    font.family: Theme.widget.fontFamily
                    font.pixelSize: 64
                }
                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 2
                    Text {
                        text: root._has ? Math.round(root.c.temperature) + WeatherService.unit : ""
                        color: Theme.widget.textColor
                        font.family: Theme.widget.fontFamily
                        font.pixelSize: 40
                        font.bold: true
                    }
                    Text {
                        text: root._has ? Translation.tr(root.c.text) + "  ·  " + WeatherService.place.name : ""
                        color: Theme.widget.textColor
                        font.family: Theme.widget.fontFamily
                        font.pixelSize: Theme.widget.fontSize
                    }
                    Text {
                        text: WeatherService.available
                            ? Translation.tr("Feels like") + " " + WeatherService.degrees(root.c.feels_like)
                              + "  ·  󰖎 " + (root.c.humidity ?? "–") + "%"
                              + "  ·  󰖝 " + (root.c.wind_speed ?? "–") + " " + WeatherService.windUnit
                              + "  ·  " + Translation.tr("read at") + " " + root._time(WeatherService.updatedAt)
                            : ""
                        color: Theme.widget.textColorDim
                        font.family: Theme.widget.fontFamily
                        font.pixelSize: Theme.widget.fontSizeSmall
                    }
                }
            }

            // The next hours.
            Caption { visible: WeatherService.hourly.length > 0; label: Translation.tr("Next hours") }
            Flickable {
                visible: WeatherService.hourly.length > 0
                width: now.width
                height: 76
                contentWidth: hours.width
                clip: true
                Row {
                    id: hours
                    spacing: 4
                    Repeater {
                        model: WeatherService.hourly
                        delegate: Rectangle {
                            id: hour
                            required property var modelData
                            width: 52
                            height: 74
                            radius: Theme.rounding.card
                            color: Theme.widget.subtleBackground
                            Column {
                                anchors.centerIn: parent
                                spacing: 2
                                Text {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    text: root._time(hour.modelData.at)
                                    color: Theme.widget.textColorDim
                                    font.family: Theme.widget.fontFamily
                                    font.pixelSize: Theme.widget.fontSizeSmall - 1
                                }
                                Text {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    text: WeatherService.glyph(hour.modelData.kind, hour.modelData.is_day)
                                    color: Theme.widget.textColor
                                    font.family: Theme.widget.fontFamily
                                    font.pixelSize: 18
                                }
                                Text {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    text: WeatherService.degrees(hour.modelData.temperature)
                                    color: Theme.widget.textColor
                                    font.family: Theme.widget.fontFamily
                                    font.pixelSize: Theme.widget.fontSizeSmall
                                }
                                Text {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    visible: (hour.modelData.precipitation_probability ?? 0) >= 20
                                    text: hour.modelData.precipitation_probability + "%"
                                    color: Theme.colors.primary
                                    font.family: Theme.widget.fontFamily
                                    font.pixelSize: Theme.widget.fontSizeSmall - 2
                                }
                            }
                        }
                    }
                }
            }

            // The next days.
            Caption { visible: WeatherService.daily.length > 0; label: Translation.tr("Next days") }
            Repeater {
                model: WeatherService.daily
                delegate: Item {
                    id: day
                    required property var modelData
                    required property int index
                    width: now.width
                    height: 30
                    Text {
                        anchors { left: parent.left; leftMargin: 6; verticalCenter: parent.verticalCenter }
                        width: 110
                        text: day.index === 0 ? Translation.tr("Today") : new Date(day.modelData.at).toLocaleDateString(Qt.locale(), "dddd")
                        color: Theme.widget.textColor
                        font.family: Theme.widget.fontFamily
                        font.pixelSize: Theme.widget.fontSize
                    }
                    Text {
                        x: 120
                        anchors.verticalCenter: parent.verticalCenter
                        width: 200
                        elide: Text.ElideRight
                        text: WeatherService.glyph(day.modelData.kind, true) + "  " + Translation.tr(day.modelData.text)
                        color: Theme.widget.textColor
                        font.family: Theme.widget.fontFamily
                        font.pixelSize: Theme.widget.fontSizeSmall
                    }
                    Text {
                        x: 330
                        anchors.verticalCenter: parent.verticalCenter
                        text: (day.modelData.precipitation_probability ?? 0) > 0 ? "󰖗 " + day.modelData.precipitation_probability + "%" : ""
                        color: Theme.colors.primary
                        font.family: Theme.widget.fontFamily
                        font.pixelSize: Theme.widget.fontSizeSmall
                    }
                    Text {
                        x: 400
                        anchors.verticalCenter: parent.verticalCenter
                        text: "󰖜 " + root._time(day.modelData.sunrise) + "   󰖛 " + root._time(day.modelData.sunset)
                        color: Theme.widget.textColorDim
                        font.family: Theme.widget.fontFamily
                        font.pixelSize: Theme.widget.fontSizeSmall
                    }
                    Text {
                        anchors { right: parent.right; rightMargin: 6; verticalCenter: parent.verticalCenter }
                        text: WeatherService.degrees(day.modelData.min) + "  /  " + WeatherService.degrees(day.modelData.max)
                        color: Theme.widget.textColor
                        font.family: Theme.widget.fontFamily
                        font.pixelSize: Theme.widget.fontSize
                    }
                }
            }
            Text {
                text: Translation.tr("Forecast by Open-Meteo")
                color: Theme.widget.textColorDim
                font.family: Theme.widget.fontFamily
                font.pixelSize: Theme.widget.fontSizeSmall - 1
            }
        }
    }

    // ── Place ─────────────────────────────────────────────────────────────────
    Column {
        visible: WeatherMenu.view === "place"
        anchors { top: banner.bottom; topMargin: 10; left: parent.left; right: parent.right; bottom: parent.bottom }
        spacing: 10

        Text {
            text: WeatherService.place ? "󰍎  " + [WeatherService.place.name, WeatherService.place.region, WeatherService.place.country].filter(s => s).join(", ")
                : Translation.tr("No place is chosen")
            color: Theme.widget.textColor
            font.family: Theme.widget.fontFamily
            font.pixelSize: Theme.widget.fontSize
        }
        Row {
            spacing: 10
            DimText { anchors.verticalCenter: parent.verticalCenter; text: Translation.tr("Temperatures in") }
            Segments {
                options: [{ "id": false, "label": "Celsius" }, { "id": true, "label": "Fahrenheit" }]
                current: WeatherService.fahrenheit
                onChosen: id => WeatherService.setFahrenheit(id)
            }
            PillButton { glyph: "󰑓"; text: "Read now"; enabled: WeatherService.place !== null; onClicked: WeatherService.refresh() }
        }
        SearchBox {
            id: search
            width: parent.width
            hint: "Look for a place: a town, a city"
            onTextChanged: lookup.restart()
            onAccepted: lookup.triggered()
        }
        Timer {
            id: lookup
            interval: 400
            onTriggered: {
                const q = search.text.trim()
                if (q.length < 2) {
                    root._found = []
                    return
                }
                root._looking = true
                WeatherService.search(q, places => {
                    root._looking = false
                    root._found = places
                })
            }
        }
        Text {
            visible: root._looking
            text: Translation.tr("Looking…")
            color: Theme.widget.textColorDim
            font.family: Theme.widget.fontFamily
            font.pixelSize: Theme.widget.fontSizeSmall
        }
        Repeater {
            model: root._found
            delegate: Rectangle {
                id: place
                required property var modelData
                width: parent.width
                height: 36
                radius: Theme.rounding.card
                color: placeHover.containsMouse ? Theme.widget.activeBackground : Theme.widget.subtleBackground
                Text {
                    anchors { left: parent.left; leftMargin: 12; verticalCenter: parent.verticalCenter }
                    text: "󰍎  " + [place.modelData.name, place.modelData.region, place.modelData.country].filter(s => s).join(", ")
                        + "   " + Number(place.modelData.latitude).toFixed(2) + ", " + Number(place.modelData.longitude).toFixed(2)
                    color: Theme.widget.textColor
                    font.family: Theme.widget.fontFamily
                    font.pixelSize: Theme.widget.fontSizeSmall
                }
                MouseArea {
                    id: placeHover
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        WeatherService.choose(place.modelData)
                        search.text = ""
                        root._found = []
                        WeatherMenu.view = "now"
                    }
                }
            }
        }
    }
}
