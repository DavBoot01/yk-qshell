pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls.Basic as QC

import qs.themes
import qs.services
import qs.modules.audio
import qs.modules.session
import qs.modules.display
import qs.widgets

// PowerPanel — the power page of the right panel, opened by the battery chip and the brightness chip:
//
//   Battery     its charge, what it is doing and for how long; its health, cycles, rate and energy; its
//               charge over the last hours (or its rate), as UPower kept it; the power profile, where the
//               host has a profile daemon; the charge limit, where the battery has one (Battery, from the
//               Plugin power)
//   Others      the other batteries UPower knows: a phone's, a mouse's, a headset's
//   Brightness  the screen's light and the keyboard's, each a slider (Brightness, from the Plugin brightness)
//   Screen      the night light and idleness on and off, and the display manager (DisplayService,
//               IdleService)
//   Session     keep the host awake; lock, suspend, and the session menu (SessionService, from the Plugin
//               session); the power's settings (PowerMenu)
//
// `preferredHeight` is the whole list: the panel fits it.
//
// As glass has it (Theme.glass): the battery, its chart and the lights each a card (Card); the headings in
// capitals.
Item {
    id: root

    // Done here (a choice made, an action that leaves): whoever shows it closes it.
    signal done()

    implicitWidth:  parent ? parent.width  : 0
    implicitHeight: parent ? parent.height : 0

    // A section's heading.
    component Heading: Text {
        color: Theme.widget.textColorDim
        font.family:    Theme.glass.enabled ? Theme.glass.sans : Theme.widget.fontFamily
        font.pixelSize: Theme.widget.fontSizeSmall
        font.bold: true
        font.capitalization: Theme.glass.enabled ? Font.AllUppercase : Font.MixedCase
        font.letterSpacing:  Theme.glass.enabled ? 0.9 : 0
        leftPadding: Theme.glass.enabled ? 4 : 0
        topPadding: 6
    }

    // A light: its glyph, a slider, its share.
    component LightRow: Item {
        id: lightRow
        required property var light
        property string glyph: "󰃠"
        width: parent ? parent.width : 0
        height: 30
        Text {
            id: lightGlyph
            anchors { left: parent.left; verticalCenter: parent.verticalCenter }
            width: 24
            text: lightRow.glyph
            color: Theme.colors.primary
            font.family:    Theme.widget.fontFamily
            font.pixelSize: Theme.widget.fontSize
        }
        VolumeSlider {
            anchors { left: lightGlyph.right; right: lightShare.left; rightMargin: 10; verticalCenter: parent.verticalCenter }
            max: 100
            step: Brightness.stepPercent
            value: Brightness.percentOf(lightRow.light)
            onMoved: v => Brightness.setLight(lightRow.light.id, Math.max(lightRow.light.kind === "screen" ? 1 : 0, v))
        }
        Text {
            id: lightShare
            anchors { right: parent.right; verticalCenter: parent.verticalCenter }
            width: 40
            horizontalAlignment: Text.AlignRight
            text: Brightness.percentOf(lightRow.light) + "%"
            color: Theme.widget.textColor
            font.family:    Theme.widget.fontFamily
            font.pixelSize: Theme.widget.fontSizeSmall
        }
    }


    readonly property real preferredHeight: Math.min(820, scroll.y + list.implicitHeight + 4)

    // The chart: "charge" or "rate", over `_span` seconds.
    property string _kind: "charge"
    property int _span: 6 * 3600
    property var _points: []

    // Its panel's page shown, the panel open (PageStack tells it).
    property bool shown: false
    readonly property bool _open: root.shown
    Binding {
        target: Battery
        property: "pageShown"
        value: true
        when: root.shown
        restoreMode: Binding.RestoreBindingOrValue
    }

    function _askHistory(): void {
        if (!Battery.present || !Battery.hasHistory)
            return
        Battery.history(root._kind, root._span, points => root._points = points)
    }
    on_OpenChanged: if (_open) _askHistory()
    on_KindChanged: _askHistory()
    on_SpanChanged: _askHistory()
    // While open, the chart's newest end follows the battery.
    Timer {
        interval: 60000
        repeat: true
        running: root._open
        onTriggered: root._askHistory()
    }

    function _duration(minutes: int): string {
        if (minutes < 0) return ""
        if (minutes < 60) return minutes + " min"
        return Math.floor(minutes / 60) + " h " + (minutes % 60 < 10 ? "0" : "") + (minutes % 60) + " min"
    }

    QC.ScrollView {
        id: scroll
        anchors.fill: parent
        clip: true
        QC.ScrollBar.horizontal.policy: QC.ScrollBar.AlwaysOff

        Column {
            id: list
            width: scroll.availableWidth
            spacing: Theme.glass.enabled ? 10 : 8

            // ── Battery ───────────────────────────────────────────────────────
            Card {
            visible: Battery.present
            width: list.width
            Column {
            id: batteryCard
            width: parent.width
            spacing: Theme.glass.enabled ? 12 : 8
            Item {
                width: batteryCard.width
                height: 54

                Text {
                    id: bigGlyph
                    anchors { left: parent.left; verticalCenter: parent.verticalCenter }
                    text: Battery.charging ? "󰂄" : Battery.full ? "󰁹" : Battery.percent <= 10 ? "󰂎" : Battery.percent <= 30 ? "󰁻" : Battery.percent <= 60 ? "󰁾" : "󰂁"
                    color: Battery.warning === "critical" || Battery.warning === "action" ? Theme.widget.colorCritical
                         : Battery.warning === "low" ? Theme.widget.colorWarn : Theme.colors.primary
                    font.family: Theme.widget.fontFamily
                    font.pixelSize: 38
                }
                Column {
                    anchors { left: bigGlyph.right; leftMargin: 12; verticalCenter: parent.verticalCenter }
                    spacing: 2
                    Text {
                        text: Battery.percent + "%"
                        color: Theme.widget.textColor
                        font.family: Theme.glass.enabled ? Theme.glass.mono : Theme.widget.fontFamily
                        font.pixelSize: Theme.glass.enabled ? 24 : Theme.widget.fontSizeLarge ?? 18
                        font.bold: true
                    }
                    Text {
                        text: Battery.charging ? Translation.tr("Charging") + (Battery.timeToFull >= 0 ? " · " + Translation.tr("full in") + " " + root._duration(Battery.timeToFull) : "")
                            : Battery.full ? Translation.tr("Full")
                            : Battery.onBattery ? Translation.tr("On battery") + (Battery.timeToEmpty >= 0 ? " · " + root._duration(Battery.timeToEmpty) + " " + Translation.tr("left") : "")
                            : Translation.tr("Plugged in, not charging")
                        color: Theme.widget.textColorDim
                        font.family: Theme.widget.fontFamily
                        font.pixelSize: Theme.widget.fontSizeSmall
                    }
                }
            }

            Flow {
                width: batteryCard.width
                spacing: 8
                Repeater {
                    model: [
                        { "label": Battery.charging ? "Charging at" : "Drawing", "text": Battery.powerNow.toFixed(1) + " W" },
                        { "label": "Health", "text": Battery.healthPercent + "%" },
                        { "label": "Cycles", "text": Battery.cycles >= 0 ? String(Battery.cycles) : "—" },
                        { "label": "Energy", "text": Battery.own ? Battery.own.energy.toFixed(1) + " / " + Battery.own.energy_full.toFixed(1) + " Wh" : "—" }
                    ]
                    delegate: Column {
                        id: fact
                        required property var modelData
                        width: (batteryCard.width - 24) / 4
                        spacing: Theme.glass.enabled ? 3 : 1
                        Text {
                            text: Translation.tr(fact.modelData.label)
                            color: Theme.widget.textColorDim
                            font.family: Theme.widget.fontFamily
                            font.pixelSize: Theme.widget.fontSizeSmall - 1
                        }
                        Text {
                            text: fact.modelData.text
                            color: Theme.widget.textColor
                            font.family: Theme.glass.enabled ? Theme.glass.mono : Theme.widget.fontFamily
                            font.pixelSize: Theme.widget.fontSizeSmall
                            font.bold: true
                        }
                    }
                }
            }
            }
            }

            // The chart, and what it shows.
            Card {
            visible: Battery.present && Battery.hasHistory
            width: list.width
            Column {
            id: chartCard
            width: parent.width
            spacing: 8
            Row {
                spacing: 4
                Repeater {
                    model: [
                        { "kind": "charge", "span": 6 * 3600,  "label": "Charge 6 h" },
                        { "kind": "charge", "span": 24 * 3600, "label": "24 h" },
                        { "kind": "charge", "span": 7 * 86400, "label": "7 d" },
                        { "kind": "rate",   "span": 6 * 3600,  "label": "Rate 6 h" }
                    ]
                    delegate: PillButton {
                        required property var modelData
                        text: modelData.label
                        on: root._kind === modelData.kind && root._span === modelData.span
                        onClicked: { root._kind = modelData.kind; root._span = modelData.span }
                    }
                }
            }
            HistoryChart {
                width: chartCard.width
                points: root._points
                max: root._kind === "charge" ? 100 : 0
                unit: root._kind === "charge" ? "%" : " W"
            }
            }
            }

            // The profile, where the host has a daemon.
            Row {
                visible: Battery.profiles.length > 0
                spacing: 4
                Repeater {
                    model: Battery.profiles
                    delegate: PillButton {
                        required property string modelData
                        glyph: modelData === "power-saver" ? "󰌪" : modelData === "performance" ? "󰓅" : "󰾅"
                        text: modelData === "power-saver" ? "Saver" : modelData === "performance" ? "Performance" : "Balanced"
                        on: Battery.profile === modelData
                        onClicked: Battery.setProfile(modelData)
                    }
                }
            }
            PillButton {
                visible: Battery.profiles.includes("power-saver") && Battery.present
                glyph: "󰌪"
                text: Battery.saverOnBattery ? "Saver on battery: on" : "Saver on battery: off"
                on: Battery.saverOnBattery
                onClicked: Battery.setSaverOnBattery(!Battery.saverOnBattery)
            }
            Text {
                visible: Battery.profilesNote !== ""
                text: "󰀦  " + Translation.tr("Performance held back") + ": " + Battery.profilesNote
                color: Theme.widget.colorWarn
                font.family: Theme.widget.fontFamily
                font.pixelSize: Theme.widget.fontSizeSmall
            }

            // The charge limit, where the battery has one.
            Item {
                visible: Battery.chargeLimit !== null && Battery.chargeLimit.supported
                width: list.width
                height: 28
                Text {
                    anchors { left: parent.left; verticalCenter: parent.verticalCenter }
                    text: "󰂏  " + Translation.tr("Charge limit")
                          + (Battery.chargeLimit && Battery.chargeLimit.end > 0 ? " · " + Battery.chargeLimit.start + "–" + Battery.chargeLimit.end + "%" : "")
                    color: Theme.widget.textColor
                    font.family: Theme.widget.fontFamily
                    font.pixelSize: Theme.widget.fontSizeSmall
                }
                PillButton {
                    anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                    text: Battery.chargeLimit && Battery.chargeLimit.enabled ? "On" : "Off"
                    on: Battery.chargeLimit !== null && Battery.chargeLimit.enabled
                    onClicked: Battery.setChargeLimit(!(Battery.chargeLimit && Battery.chargeLimit.enabled))
                }
            }

            Text {
                visible: Battery.lastError !== ""
                width: list.width
                wrapMode: Text.WordWrap
                text: "󰀨  " + Battery.lastError
                color: Theme.widget.colorCritical
                font.family: Theme.widget.fontFamily
                font.pixelSize: Theme.widget.fontSizeSmall
            }

            // ── Other batteries ───────────────────────────────────────────────
            readonly property var _others: Battery.devices.filter(d => !d.power_supply && d.present && d.kind !== "line-power")
            Heading {
                visible: list._others.length > 0
                text: Translation.tr("Other batteries")
            }
            Repeater {
                model: list._others
                delegate: Item {
                    id: other

                    required property var modelData
                    width: list.width
                    height: 22
                    Text {
                        anchors { left: parent.left; verticalCenter: parent.verticalCenter }
                        width: parent.width - 60
                        elide: Text.ElideRight
                        text: ({ "phone": "󰏲", "mouse": "󰍽", "keyboard": "󰌌", "headset": "󰋎", "headphones": "󰋋", "gaming-input": "󰊴", "tablet": "󰓶", "pen": "󰏪" }[other.modelData.kind] ?? "󰂑")
                              + "  " + ([other.modelData.vendor, other.modelData.model].filter(x => !!x).join(" ") || other.modelData.id)
                        color: Theme.widget.textColor
                        font.family: Theme.widget.fontFamily
                        font.pixelSize: Theme.widget.fontSizeSmall
                    }
                    Text {
                        anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                        text: Math.round(other.modelData.percentage) + "%"
                        color: other.modelData.percentage <= 15 ? Theme.widget.colorCritical : Theme.widget.textColorDim
                        font.family: Theme.widget.fontFamily
                        font.pixelSize: Theme.widget.fontSizeSmall
                    }
                }
            }

            // ── Brightness ────────────────────────────────────────────────────
            Heading {
                visible: Brightness.lights.length > 0
                text: Translation.tr("Brightness")
            }
            Card {
            visible: Brightness.lights.length > 0
            width: list.width
            padding: Theme.glass.enabled ? 10 : 0
            Column {
            width: parent.width
            spacing: 8
            Repeater {
                model: Brightness.lights
                delegate: LightRow {
                    required property var modelData
                    light: modelData
                    glyph: modelData.kind === "keyboard" ? "󰌌" : "󰃠"
                }
            }
            }
            }
            Text {
                visible: Brightness.lastError !== ""
                width: list.width
                wrapMode: Text.WordWrap
                text: "󰀨  " + Brightness.lastError
                color: Theme.widget.colorCritical
                font.family:    Theme.widget.fontFamily
                font.pixelSize: Theme.widget.fontSizeSmall
            }

            // ── Night light and the screens ───────────────────────────────────
            Heading {
                visible: DisplayService.ready
                text: Translation.tr("Screen")
            }
            Flow {
                visible: DisplayService.ready
                width: list.width
                spacing: 6
                PillButton {
                    glyph: DisplayService.nightOn ? "󰖔" : "󰖙"
                    text: DisplayService.nightOn ? Translation.tr("Night light") + " · " + (DisplayService.night?.temperature ?? "") + " K" : "Night light"
                    on: DisplayService.nightOn
                    enabled: DisplayService.nightSupported
                    onClicked: DisplayService.toggleNight()
                }
                PillButton {
                    glyph: IdleService.enabled ? "󰒲" : "󰒳"
                    text: IdleService.enabled ? "Idle: on" : "Idle: off"
                    on: IdleService.enabled
                    onClicked: IdleService.set("enabled", !IdleService.enabled)
                }
                PillButton {
                    glyph: "󰍹"
                    text: "Display…"
                    onClicked: DisplayMenu.open(DisplayMenu.focusedScreen(), "monitors")
                }
            }

            // ── Session ───────────────────────────────────────────────────────
            Heading {
                visible: SessionService.ready
                text: Translation.tr("Session")
            }
            Flow {
                visible: SessionService.ready
                width: list.width
                spacing: 6
                PillButton {
                    glyph: SessionService.keepAwake ? "󰅶" : "󰛊"
                    text: SessionService.keepAwake ? "Kept awake" : "Keep awake"
                    on: SessionService.keepAwake
                    onClicked: SessionService.setKeepAwake(!SessionService.keepAwake)
                }
                PillButton {
                    glyph: "󰌾"
                    text: "Lock"
                    onClicked: { root.done(); LockService.lock() }
                }
                PillButton {
                    glyph: "󰒲"
                    text: "Suspend"
                    enabled: SessionService.may("suspend")
                    onClicked: { root.done(); SessionService.suspend() }
                }
                PillButton {
                    glyph: "󰐥"
                    text: "More…"
                    onClicked: SessionMenu.open(SessionMenu.focusedScreen())
                }
                PillButton {
                    glyph: "󰒓"
                    text: "Power settings…"
                    onClicked: PowerMenu.open(PowerMenu.focusedScreen())
                }
            }
        }
    }
}
