pragma ComponentBehavior: Bound

import QtQuick

import qs.themes
import qs.services

// MonthGrid — a month, Monday first, with ISO week numbers: six rows always, the neighbouring months' days
// dimmed. Today filled, the selected day ringed, a day with events (Calendar) dotted; a click on a day
// emits picked(date). The days view of the clock page's calendar (ClockPage).
Column {
    id: root

    required property int year
    required property int month           // 0-based
    required property var today
    required property var selected
    property real weekWidth:  22
    property real cellWidth:  28
    property real cellHeight: 28

    signal picked(var date)

    readonly property var _loc: Qt.locale(Translation.effectiveCode)

    function _same(date: var, y: int, m: int, d: int): bool {
        return date.getFullYear() === y && date.getMonth() === m && date.getDate() === d
    }

    function _cap(s: string): string {
        return s.length ? s.charAt(0).toLocaleUpperCase() + s.slice(1) : s
    }

    // ISO 8601 week of a date.
    function _week(y: int, m: int, d: int): int {
        const t = new Date(Date.UTC(y, m, d))
        t.setUTCDate(t.getUTCDate() + 3 - (t.getUTCDay() + 6) % 7)
        const jan4 = new Date(Date.UTC(t.getUTCFullYear(), 0, 4))
        return 1 + Math.round(((t - jan4) / 86400000 - 3 + (jan4.getUTCDay() + 6) % 7) / 7)
    }

    spacing: 2

    Row {
        Text {
            width:  root.weekWidth
            height: root.cellHeight
            text:   "#"
            color:  Theme.widget.textColorDim
            opacity: 0.6
            font.family:    Theme.widget.fontFamily
            font.pixelSize: Theme.widget.fontSizeSmall - 1
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment:   Text.AlignVCenter
        }
        Repeater {
            model: 7
            Text {
                required property int index
                width:  root.cellWidth
                height: root.cellHeight
                // Qt counts days from Sunday = 0; the week starts on Monday.
                text:   root._cap(root._loc.dayName((index + 1) % 7, Locale.ShortFormat)).slice(0, 2)
                // Glass: the weekend's in the accent.
                color:  Theme.glass.enabled && index >= 5 ? Theme.colors.primary : Theme.widget.textColorDim
                font.family:    Theme.widget.fontFamily
                font.pixelSize: Theme.widget.fontSizeSmall
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment:   Text.AlignVCenter
            }
        }
    }

    Repeater {
        model: 6
        Row {
            id: week
            required property int index
            // The Monday this row starts on.
            readonly property var monday: {
                const first = new Date(root.year, root.month, 1)
                const offset = (first.getDay() + 6) % 7
                return new Date(root.year, root.month, 1 - offset + index * 7)
            }

            Text {
                width:  root.weekWidth
                height: root.cellHeight
                text:   root._week(week.monday.getFullYear(), week.monday.getMonth(), week.monday.getDate())
                color:  Theme.widget.textColorDim
                opacity: 0.6
                font.family:    Theme.widget.fontFamily
                font.pixelSize: Theme.widget.fontSizeSmall - 1
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment:   Text.AlignVCenter
            }

            Repeater {
                model: 7
                CalCell {
                    required property int index
                    readonly property var date: new Date(week.monday.getFullYear(),
                                                         week.monday.getMonth(),
                                                         week.monday.getDate() + index)
                    width:    root.cellWidth
                    height:   root.cellHeight
                    round:    true
                    text:     String(date.getDate())
                    outside:  date.getMonth() !== root.month
                    weekend:  index >= 5
                    current:  root._same(date, root.today.getFullYear(), root.today.getMonth(), root.today.getDate())
                    chosen:   root._same(root.selected, date.getFullYear(), date.getMonth(), date.getDate())
                    marked:   Calendar.eventsOn(date).length > 0
                    onClicked: root.picked(date)
                }
            }
        }
    }
}
