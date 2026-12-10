pragma ComponentBehavior: Bound

import QtQuick

import qs.themes
import qs.services

// Agenda — a day's events, as Calendar holds them: the day, "No events" or what went wrong, and the events,
// whole days first, each with its time and its place; opened at the first not yet over. Below the
// calendar on the clock page (ClockPage), for the day selected.
Column {
    id: root

    required property var day

    visible: Calendar.ready || Calendar.error !== ""
    spacing: 10

    readonly property var _loc: Qt.locale(Translation.effectiveCode)

    // The selected day's events, whole days first.
    readonly property var _agenda: {
        const list = Calendar.eventsOn(day).slice()
        list.sort((a, b) => (b.all_day - a.all_day) || (a.start - b.start))
        return list
    }

    function _when(e: var): string {
        if (e.all_day)
            return Translation.tr("All day")
        const s = new Date(e.start), t = new Date(e.end)
        const fmt = d => Qt.formatTime(d, "HH:mm")
        return e.end > e.start ? fmt(s) + " – " + fmt(t) : fmt(s)
    }

    function _cap(s: string): string {
        return s.length ? s.charAt(0).toLocaleUpperCase() + s.slice(1) : s
    }

    Text {
        width: parent.width
        visible: Calendar.ready || Calendar.error !== ""
        text: root._cap(root.day.toLocaleDateString(root._loc, "dddd d MMMM"))
        color: Theme.widget.textColor
        font.family: Theme.widget.fontFamily
        font.pixelSize: Theme.widget.fontSize
        font.bold: true
    }

    Text {
        width: parent.width
        visible: Calendar.error !== "" || (Calendar.ready && root._agenda.length === 0)
        text: Calendar.error !== "" ? Calendar.error : Translation.tr("No events")
        color: Theme.widget.textColorDim
        wrapMode: Text.Wrap
        font.family: Theme.widget.fontFamily
        font.pixelSize: Theme.widget.fontSizeSmall
    }

    Flickable {
        id: agenda
        width: parent.width
        height: Math.min(contentHeight, 168)
        visible: root._agenda.length > 0
        contentHeight: agendaList.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        // A day's agenda opens at the first event not yet over, whole days aside.
        function _toPresent(): void {
            const list = root._agenda
            let i = list.findIndex(e => !e.all_day && e.end > DateTime.now)
            const item = i > 0 ? agendaRepeater.itemAt(i) : null
            contentY = item ? Math.max(0, Math.min(item.y, contentHeight - height)) : 0
        }
        onContentHeightChanged: _toPresent()
        Connections {
            target: root
            function on_AgendaChanged(): void { Qt.callLater(agenda._toPresent) }
        }

        Column {
            id: agendaList
            width: agenda.width
            spacing: 6
            Repeater {
                id: agendaRepeater
                model: root._agenda
                Row {
                    id: entry
                    required property var modelData
                    readonly property bool current: !modelData.all_day && modelData.start <= DateTime.now && DateTime.now < modelData.end
                    width: agendaList.width
                    spacing: 8

                    Rectangle {
                        width: 3
                        height: entryText.implicitHeight
                        radius: 1.5
                        color: Theme.colors.primary
                        opacity: entry.current ? 1 : 0.45
                    }
                    Column {
                        id: entryText
                        width: parent.width - 11
                        Text {
                            width: parent.width
                            text: entry.modelData.title || Translation.tr("(no title)")
                            elide: Text.ElideRight
                            color: entry.current ? Theme.colors.primary : Theme.widget.textColor
                            font.family: Theme.widget.fontFamily
                            font.pixelSize: Theme.widget.fontSizeSmall
                            font.bold: entry.current
                        }
                        Text {
                            width: parent.width
                            text: root._when(entry.modelData)
                                + (entry.modelData.location ? " · " + entry.modelData.location : "")
                            elide: Text.ElideRight
                            color: Theme.widget.textColorDim
                            font.family: Theme.widget.fontFamily
                            font.pixelSize: Theme.widget.fontSizeSmall - 1
                        }
                    }
                }
            }
        }
    }
}
