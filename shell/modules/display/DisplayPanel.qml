pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls.Basic as QC

import qs.themes
import qs.services
import qs.widgets
import qs.modules.audio

// DisplayPanel — the screen and the keyboard, in the middle of the screen (DisplayMenu, contentId
// "display"), in four views:
//
//   Monitors     every monitor Hyprland knows, each opened to its mode, scale, rotation, adaptive sync, off
//                and on, asleep and awake (DisplayService, from the Plugin display)
//   Night light  on and off, its warmth, and when: by hand, between two times, or from sunset to sunrise at
//                the weather's place (DisplayService)
//   Keyboard     the layouts given, the one in use, and others added from those XKB knows
//                (KeyboardService, from the Plugin keyboard)
//
// Tab and Shift+Tab turn the view; Esc closes.
FocusScope {
    id: root

    // Done here (a choice made, an action that leaves): whoever shows it closes it.
    signal done()
    focus: true

    readonly property real preferredWidth: 760
    readonly property real preferredHeight: 620

    property string _open: ""

    readonly property var _views: [
        { "id": "monitors", "icon": "󰍹", "label": "Monitors", "count": DisplayService.monitors.filter(m => !m.disabled).length },
        { "id": "night", "icon": DisplayService.nightOn ? "󰖔" : "󰖙", "label": "Night light" },
        { "id": "keyboard", "icon": "󰌌", "label": "Keyboard", "count": KeyboardService.layouts.length }
    ]

    Keys.onPressed: event => {
        if (event.key === Qt.Key_Tab) DisplayMenu.view = tabs.turned(1)
        else if (event.key === Qt.Key_Backtab) DisplayMenu.view = tabs.turned(-1)
        else if (event.key === Qt.Key_Escape) root.done()
        else return
        event.accepted = true
    }

    component Line: Text {
        width: parent ? parent.width : 0
        wrapMode: Text.WordWrap
        color: Theme.widget.textColorDim
        font.family: Theme.widget.fontFamily
        font.pixelSize: Theme.widget.fontSizeSmall
    }

    // A labelled row: a word on the left, a choice on the right.
    component Setting: Row {
        property alias label: name.text
        default property alias choice: holder.data
        spacing: 12
        DimText { id: name; anchors.verticalCenter: parent.verticalCenter; width: 150 }
        Item { id: holder; anchors.verticalCenter: parent.verticalCenter; width: childrenRect.width; height: childrenRect.height }
    }

    ViewTabs {
        id: tabs
        anchors { top: parent.top; horizontalCenter: parent.horizontalCenter }
        views: root._views
        current: DisplayMenu.view
        onChosen: id => DisplayMenu.view = id
    }

    Banner {
        id: banner
        anchors { top: tabs.bottom; topMargin: 10; left: parent.left; right: parent.right }
        level: 2
        text: DisplayService.lastError || KeyboardService.lastError
            || (DisplayMenu.view === "monitors" && DisplayService.ready && !DisplayService.available ? DisplayService.reason : "")
            || (DisplayMenu.view === "night" && DisplayService.night && DisplayService.night.supported === false ? DisplayService.night.reason ?? "" : "")
    }

    QC.ScrollView {
        id: scroll
        anchors { top: banner.bottom; topMargin: 10; left: parent.left; right: parent.right; bottom: parent.bottom }
        clip: true
        QC.ScrollBar.horizontal.policy: QC.ScrollBar.AlwaysOff

        Column {
            id: list
            width: scroll.availableWidth - 10
            spacing: 8

            // ── Monitors ──────────────────────────────────────────────────────
            Repeater {
                model: DisplayMenu.view === "monitors" ? DisplayService.monitors : []
                delegate: MonitorCard {
                    required property var modelData
                    width: list.width
                    monitor: modelData
                    expanded: root._open === modelData.name
                    onToggled: root._open = expanded ? "" : modelData.name
                }
            }
            Line {
                visible: DisplayMenu.view === "monitors"
                topPadding: 6
                text: Translation.tr("A change lasts until Hyprland reads its configuration again, or a monitor profile is applied: to keep it, put it in the profile.")
            }

            // ── Night light ───────────────────────────────────────────────────
            Column {
                id: night
                visible: DisplayMenu.view === "night"
                width: list.width
                spacing: 14

                readonly property var n: DisplayService.night ?? ({})
                readonly property var sch: n.schedule ?? ({ "mode": "manual", "from": "20:00", "to": "07:00" })

                Row {
                    spacing: 12
                    PillButton {
                        glyph: DisplayService.nightOn ? "󰖔" : "󰖙"
                        text: DisplayService.nightOn ? "On" : "Off"
                        on: DisplayService.nightOn
                        enabled: DisplayService.nightSupported
                        onClicked: DisplayService.toggleNight()
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: {
                            const n = night.n
                            if (n.forced !== null && n.forced !== undefined)
                                return Translation.tr("Turned by hand until the schedule next changes")
                            if (n.scheduled === true) return Translation.tr("On by the schedule")
                            if (n.scheduled === false) return Translation.tr("Off by the schedule")
                            return (n.outputs ?? []).length > 0 ? Translation.tr("Warming") + " " + n.outputs.join(", ") : ""
                        }
                        color: Theme.widget.textColorDim
                        font.family: Theme.widget.fontFamily
                        font.pixelSize: Theme.widget.fontSizeSmall
                    }
                }

                Setting {
                    label: Translation.tr("Warmth") + "  " + (night.n.temperature ?? 4000) + " K"
                    VolumeSlider {
                        width: 360
                        max: 100
                        step: 5
                        // 6500 K at the left, 1500 K at the right: warmer as it goes.
                        value: Math.round((6500 - (night.n.temperature ?? 4000)) / 50)
                        onMoved: v => tempTimer.ask(6500 - v * 50)
                        Timer {
                            id: tempTimer
                            property int want: 4000
                            function ask(k: int): void { want = Math.max(1500, Math.min(6500, k)); restart() }
                            interval: 150
                            onTriggered: DisplayService.setNight({ "temperature": want })
                        }
                    }
                }

                Setting {
                    label: Translation.tr("When")
                    Segments {
                        options: [{ "id": "manual", "label": "By hand" }, { "id": "times", "label": "Between times" },
                                  { "id": "sun", "label": "Sunset to sunrise", "enabled": WeatherService.place !== null }]
                        current: night.sch.mode
                        onChosen: id => {
                            const s = Object.assign({}, night.sch, { "mode": id })
                            if (id === "sun" && WeatherService.place) {
                                s.latitude = WeatherService.place.latitude
                                s.longitude = WeatherService.place.longitude
                            }
                            DisplayService.setNight({ "schedule": s })
                        }
                    }
                }
                Row {
                    visible: night.sch.mode === "times"
                    spacing: 10
                    Field {
                        id: fromField
                        width: 120
                        label: Translation.tr("From")
                        text: night.sch.from ?? "20:00"
                        onAccepted: timesApply.clicked()
                    }
                    Field {
                        id: toField
                        width: 120
                        label: Translation.tr("To")
                        text: night.sch.to ?? "07:00"
                        onAccepted: timesApply.clicked()
                    }
                    PillButton {
                        id: timesApply
                        anchors.bottom: parent.bottom
                        glyph: "󰄬"
                        text: "Apply"
                        onClicked: DisplayService.setNight({ "schedule": { "mode": "times", "from": fromField.text.trim(), "to": toField.text.trim() } })
                    }
                }
                Line {
                    visible: night.sch.mode === "sun" || WeatherService.place === null
                    text: WeatherService.place === null
                        ? Translation.tr("From sunset to sunrise needs a place: choose one for the weather.")
                        : Translation.tr("From sunset to sunrise at") + " " + WeatherService.place.name
                          + (night.sch.latitude !== undefined && night.sch.latitude !== WeatherService.place.latitude
                             ? " · " + Translation.tr("the schedule keeps an older place: choose it again") : "")
                }
            }

            // ── Keyboard ──────────────────────────────────────────────────────
            Column {
                id: kb
                visible: DisplayMenu.view === "keyboard"
                width: list.width
                spacing: 8

                property var known: []
                property var draft: null
                readonly property var shown: draft ?? KeyboardService.layouts
                onVisibleChanged: if (visible && known.length === 0) KeyboardService.known(l => kb.known = l)

                function nameOf(l: var): string {
                    const k = kb.known.find(x => x.layout === l.layout)
                    if (!k)
                        return l.layout + (l.variant ? " (" + l.variant + ")" : "")
                    const v = l.variant ? (k.variants ?? []).find(x => x.variant === l.variant) : null
                    return v ? v.name : k.name
                }

                Caption { label: Translation.tr("Layouts") }
                Repeater {
                    model: kb.shown
                    delegate: Rectangle {
                        id: row
                        required property var modelData
                        required property int index
                        readonly property bool _active: kb.draft === null && index === KeyboardService.active
                        width: kb.width
                        height: 40
                        radius: Theme.rounding.card
                        color: _active ? Theme.widget.activeBackground : Theme.widget.subtleBackground
                        Text {
                            anchors { left: parent.left; leftMargin: 12; verticalCenter: parent.verticalCenter }
                            text: (row._active ? "󰄬  " : "     ") + row.modelData.layout.toUpperCase() + "  ·  " + kb.nameOf(row.modelData)
                            color: Theme.widget.textColor
                            font.family: Theme.widget.fontFamily
                            font.pixelSize: Theme.widget.fontSize
                        }
                        Row {
                            anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
                            spacing: 6
                            PillButton {
                                visible: kb.draft === null && !row._active
                                text: "Use"
                                onClicked: KeyboardService.choose(row.index)
                            }
                            PillButton {
                                visible: kb.shown.length > 1
                                glyph: "󰆴"
                                danger: true
                                onClicked: kb.draft = kb.shown.filter((_, i) => i !== row.index)
                            }
                        }
                    }
                }
                Row {
                    visible: kb.draft !== null
                    spacing: 6
                    PillButton { glyph: "󰄬"; text: "Apply"; onClicked: { KeyboardService.setLayouts(kb.draft); kb.draft = null } }
                    PillButton { glyph: "󰜺"; text: "Cancel"; onClicked: kb.draft = null }
                }
                Line {
                    text: Translation.tr("Layouts given here last until Hyprland reads its configuration again: to keep them, put them in its input section.")
                }

                Caption { label: Translation.tr("Add a layout") }
                SearchBox {
                    id: kbSearch
                    width: kb.width
                    hint: "Search a layout: Italian, German, dvorak…"
                }
                Repeater {
                    model: {
                        const q = kbSearch.text.trim().toLowerCase()
                        if (q.length < 2)
                            return []
                        const out = []
                        for (const l of kb.known) {
                            if (l.name.toLowerCase().includes(q) || l.layout === q)
                                out.push({ "layout": l.layout, "variant": "", "name": l.name })
                            for (const v of (l.variants ?? []))
                                if (v.name.toLowerCase().includes(q))
                                    out.push({ "layout": l.layout, "variant": v.variant, "name": v.name })
                        }
                        return out.slice(0, 30)
                    }
                    delegate: Rectangle {
                        id: found
                        required property var modelData
                        width: kb.width
                        height: 34
                        radius: Theme.rounding.card
                        color: addHover.containsMouse ? Theme.widget.activeBackground : "transparent"
                        Text {
                            anchors { left: parent.left; leftMargin: 12; verticalCenter: parent.verticalCenter }
                            text: "󰐕  " + found.modelData.name + "   " + found.modelData.layout + (found.modelData.variant ? "(" + found.modelData.variant + ")" : "")
                            color: Theme.widget.textColor
                            font.family: Theme.widget.fontFamily
                            font.pixelSize: Theme.widget.fontSizeSmall
                        }
                        MouseArea {
                            id: addHover
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                const now = kb.shown.map(l => ({ "layout": l.layout, "variant": l.variant ?? "" }))
                                if (!now.some(l => l.layout === found.modelData.layout && l.variant === found.modelData.variant))
                                    kb.draft = now.concat([{ "layout": found.modelData.layout, "variant": found.modelData.variant }])
                                kbSearch.text = ""
                            }
                        }
                    }
                }
            }
        }
    }
}
