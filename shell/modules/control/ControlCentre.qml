pragma ComponentBehavior: Bound

import QtQuick
import Quickshell

import qs.themes
import qs.services
import qs.widgets
import qs.modules.audio
import qs.modules.display

// ControlCentre — the control centre, a page of the right panel opened by the bar's status group: what is
// switched on and off at once, the sound and the light, and the session.
//
//   Header     the account and its desktop, since when the session runs, the battery; the settings (on
//              the section last shown), the lock
//   Switches   Wi-Fi, Bluetooth, do not disturb, the night light (ControlTile): a click switches, the arrow
//              opens what each leads to — the Wi-Fi page, the Bluetooth page, the notifications (the clock's
//              page), the night light in the display manager
//   Battery    its share, its state and the time left; a click opens the power page, with its details
//   Sliders    the volume of the output, the screen's light; their name opens the sound page, the power page
//   Session    lock, log out, suspend, keep awake, reboot, power off (ControlButton); logging out, rebooting
//              and powering off want a second click within a few seconds
//
// A page of another of the panel's is asked for with opened(page): the panel shows it, with a way back.
Item {
    id: root

    // Its panel's page shown, the panel open (PageStack tells it).
    property bool shown: false
    // Done here (an action that leaves): whoever shows it closes it.
    signal done()
    // Another of the panel's pages, asked for.
    signal opened(string page)
    // The settings asked for, on their last section.
    signal settingsAsked()

    readonly property real preferredHeight: column.implicitHeight

    implicitWidth: parent ? parent.width : 0

    // The radios are read while it shows.
    Binding {
        target: NetworkSettings
        property: "controlShown"
        value: root.shown
    }

    readonly property var _session: SessionService.session
    readonly property var _loc: Qt.locale(Translation.effectiveCode)
    readonly property bool _wifiOn: NetworkSettings.radios ? !!NetworkSettings.radios.wifi : Network.type === "wifi"

    // ── The session's actions: those that leave want a second click ─────────
    property string _armed: ""
    Timer {
        id: disarm
        interval: 4000
        onTriggered: root._armed = ""
    }
    function _act(id: string): void {
        if ((id === "logout" || id === "reboot" || id === "poweroff") && root._armed !== id) {
            root._armed = id
            disarm.restart()
            return
        }
        root._armed = ""
        switch (id) {
        case "lock": root.done(); LockService.lock(); break
        case "logout": root.done(); SessionService.logout(); break
        case "suspend": root.done(); SessionService.suspend(); break
        case "awake": SessionService.setKeepAwake(!SessionService.keepAwake); break
        case "reboot": root.done(); SessionService.reboot(false); break
        case "poweroff": root.done(); SessionService.poweroff(); break
        }
    }
    onShownChanged: if (!shown) root._armed = ""

    function _duration(minutes: int): string {
        if (minutes < 0) return ""
        if (minutes < 60) return minutes + " min"
        return Math.floor(minutes / 60) + " h " + (minutes % 60 < 10 ? "0" : "") + (minutes % 60) + " min"
    }

    Column {
        id: column
        width: parent.width
        spacing: 14

        // ── The account ───────────────────────────────────────────────────────
        Item {
            width: parent.width
            height: 48

            Column {
                anchors { left: parent.left; leftMargin: 2; right: headButtons.left; rightMargin: 10; verticalCenter: parent.verticalCenter }
                spacing: 3
                Text {
                    width: parent.width
                    elide: Text.ElideRight
                    textFormat: Text.StyledText
                    readonly property string user: root._session?.user || Quickshell.env("USER") || ""
                    readonly property string desktop: root._session?.desktop || SystemInfo.desktopEnvironment || ""
                    text: "<b>" + user + "</b>" + (desktop !== "" ? "<font color=\"" + Theme.widget.textColorDim + "\"> · " + desktop + "</font>" : "")
                    color: Theme.widget.textColor
                    font.family: Theme.glass.enabled ? Theme.glass.sans : Theme.widget.fontFamily
                    font.pixelSize: Theme.widget.fontSize + 4
                }
                Text {
                    width: parent.width
                    elide: Text.ElideRight
                    visible: text !== ""
                    text: [
                        root._session?.since ? Translation.tr("since %1").arg(new Date(root._session.since).toLocaleString(root._loc, "ddd d MMM, HH:mm")) : "",
                        Battery.present ? Translation.tr("battery %1%").arg(Battery.percent) : ""
                    ].filter(s => s !== "").join(" · ")
                    color: Theme.widget.textColorDim
                    font.family: Theme.glass.enabled ? Theme.glass.sans : Theme.widget.fontFamily
                    font.pixelSize: Theme.widget.fontSizeSmall + 1
                }
            }

            Row {
                id: headButtons
                anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                spacing: 10
                ControlButton {
                    implicitWidth: 44
                    implicitHeight: 44
                    radius: 12
                    glyph: "󰒓"
                    onClicked: root.settingsAsked()
                }
                ControlButton {
                    implicitWidth: 44
                    implicitHeight: 44
                    radius: 12
                    glyph: "󰌾"
                    onClicked: root._act("lock")
                }
            }
        }

        // ── The switches ──────────────────────────────────────────────────────
        Grid {
            id: tiles
            width: parent.width
            columns: 2
            spacing: 12
            readonly property real tileWidth: (width - spacing) / 2

            ControlTile {
                width: tiles.tileWidth
                glyph: root._wifiOn ? "󰖩" : "󰖪"
                title: Translation.tr("Wi-Fi")
                subtitle: !root._wifiOn ? Translation.tr("Off")
                    : Network.type === "wifi" && Network.ssid !== "" ? Network.ssid : Translation.tr("Not connected")
                on: root._wifiOn
                ink: Theme.glass.cyan
                detail: true
                onToggled: NetworkSettings.setRadio("wifi", !root._wifiOn)
                onDetailed: root.opened("wifi")
            }
            ControlTile {
                width: tiles.tileWidth
                available: BluetoothService.available
                glyph: BluetoothService.powered ? "󰂯" : "󰂲"
                title: Translation.tr("Bluetooth")
                subtitle: !BluetoothService.available ? Translation.tr("No adapter")
                    : !BluetoothService.powered ? Translation.tr("Off")
                    : BluetoothService.connected.length > 0 ? BluetoothService.connected.map(d => d.alias).join(", ")
                    : Translation.tr("On")
                on: BluetoothService.powered
                ink: Theme.colors.primary
                detail: true
                onToggled: BluetoothService.setPowered(!BluetoothService.powered)
                onDetailed: root.opened("bluetooth")
            }
            ControlTile {
                width: tiles.tileWidth
                glyph: Notifications.dnd ? "󰂛" : "󰽥"
                title: Translation.tr("Do not disturb")
                subtitle: Notifications.list.length === 1 ? Translation.tr("1 notification")
                    : Translation.tr("%1 notifications").arg(Notifications.list.length)
                on: Notifications.dnd
                ink: Theme.colors.primary
                detail: true
                onToggled: Notifications.setDnd(!Notifications.dnd)
                onDetailed: root.opened("clock")
            }
            ControlTile {
                width: tiles.tileWidth
                available: DisplayService.ready && DisplayService.nightSupported
                glyph: "󰖔"
                title: Translation.tr("Night light")
                subtitle: DisplayService.nightOn ? (DisplayService.night?.temperature ?? "") + " K" : Translation.tr("Off")
                on: DisplayService.nightOn
                ink: Theme.widget.colorWarn
                detail: true
                onToggled: DisplayService.toggleNight()
                onDetailed: { root.done(); DisplayMenu.open(DisplayMenu.focusedScreen(), "night") }
            }
        }

        // ── The battery: its details on the power page ───────────────────────
        ControlTile {
            width: parent.width
            visible: Battery.present
            readonly property int step: Math.min(Math.floor(Battery.percent / 10), 9)
            glyph: Battery.full || (Battery.percent >= 100 && !Battery.charging) ? "󰁹"
                : Battery.charging ? ["󰢜","󰂆","󰂇","󰂈","󰢝","󰂉","󰢞","󰂊","󰂋","󰂅"][step]
                : ["󰁺","󰁻","󰁼","󰁽","󰁾","󰁿","󰂀","󰂁","󰂂","󰁹"][step]
            title: Translation.tr("Battery") + " · " + Battery.percent + "%"
            subtitle: Battery.charging ? Translation.tr("Charging") + (Battery.timeToFull >= 0 ? " · " + Translation.tr("full in") + " " + root._duration(Battery.timeToFull) : "")
                : Battery.full ? Translation.tr("Full")
                : Battery.onBattery ? Translation.tr("On battery") + (Battery.timeToEmpty >= 0 ? " · " + root._duration(Battery.timeToEmpty) + " " + Translation.tr("left") : "")
                : Translation.tr("Plugged in, not charging")
            detail: true
            onToggled: root.opened("power")
            onDetailed: root.opened("power")
        }

        // ── The sound and the light ───────────────────────────────────────────
        Card {
            width: parent.width
            padding: 18
            visible: AudioService.ready || Brightness.available

            Column {
                width: parent.width
                spacing: 8

                ControlLabel {
                    visible: AudioService.ready
                    label: Translation.tr("Volume") + (AudioService.output !== "" ? " · " + AudioService.output : "")
                    value: AudioService.muted ? Translation.tr("muted") : AudioService.volume + "%"
                    onPicked: root.opened("audio")
                }
                VolumeSlider {
                    visible: AudioService.ready
                    width: parent.width
                    value: AudioService.volume
                    muted: AudioService.muted
                    max: AudioService.maxVolume
                    step: AudioService.volumeStep
                    onMoved: v => AudioService.setVolume(v)
                }
                Item {
                    visible: AudioService.ready && Brightness.available
                    width: 1
                    height: 6
                }
                ControlLabel {
                    visible: Brightness.available
                    label: Translation.tr("Brightness")
                    value: Brightness.percent + "%"
                    onPicked: root.opened("power")
                }
                VolumeSlider {
                    visible: Brightness.available
                    width: parent.width
                    value: Brightness.percent
                    max: 100
                    step: Brightness.stepPercent
                    onMoved: v => Brightness.set(v)
                }
            }
        }

        // ── The session ───────────────────────────────────────────────────────
        Row {
            id: session
            width: parent.width
            spacing: 10
            readonly property var actions: [
                { "id": "lock",     "glyph": "󰌾", "can": "" },
                { "id": "logout",   "glyph": "󰍃", "can": "" },
                { "id": "suspend",  "glyph": "󰒲", "can": "suspend" },
                { "id": "awake",    "glyph": SessionService.keepAwake ? "󰅶" : "󰛊", "can": "" },
                { "id": "reboot",   "glyph": "󰜉", "can": "reboot" },
                { "id": "poweroff", "glyph": "󰐥", "can": "poweroff" }
            ]
            Repeater {
                model: session.actions
                delegate: ControlButton {
                    required property var modelData
                    width: (session.width - session.spacing * (session.actions.length - 1)) / session.actions.length
                    implicitHeight: 52
                    glyph: modelData.glyph
                    available: SessionService.ready && (modelData.can === "" || SessionService.may(modelData.can))
                    danger: modelData.id === "poweroff"
                    lit: root._armed === modelData.id || (modelData.id === "awake" && SessionService.keepAwake)
                    ink: root._armed === modelData.id || modelData.id === "poweroff" ? Theme.widget.colorCritical : Theme.colors.primary
                    onClicked: root._act(modelData.id)
                }
            }
        }

        // What a second click does.
        Text {
            visible: root._armed !== ""
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            text: ({
                "logout": Translation.tr("Click again to log out"),
                "reboot": Translation.tr("Click again to reboot"),
                "poweroff": Translation.tr("Click again to power off")
            })[root._armed] ?? ""
            color: Theme.widget.colorCritical
            font.family: Theme.glass.enabled ? Theme.glass.sans : Theme.widget.fontFamily
            font.pixelSize: Theme.widget.fontSizeSmall + 1
        }
    }
}
