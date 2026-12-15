pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls.Basic as QC

import qs.themes
import qs.services
import qs.widgets

// PowerSettingsPanel — the power's settings, a card each:
//
//   Idle         idleness on and off, and after how long the screen dims, the session locks, the screens
//                go off (sooner while locked) and the host suspends, on mains too or not (IdleService)
//   Keep awake   the host kept awake from the shell, and what holds it back now (SessionService)
//   Battery      the power profile and power-saver on battery, the charge limit (Battery), where the host
//                has them
FocusScope {
    id: root

    signal done()

    focus: true

    readonly property real preferredWidth: 760
    readonly property real preferredHeight: 680

    Keys.onPressed: event => {
        if (event.key === Qt.Key_Escape) {
            root.done()
            event.accepted = true
        }
    }

    readonly property string _sans: Theme.glass.enabled ? Theme.glass.sans : Theme.widget.fontFamily
    readonly property var _never: ({ "id": 0, "label": "Never" })
    function _minutes(list: var): var {
        return [root._never].concat(list.map(m => ({ "id": Math.round(m * 60), "label": m < 1 ? Math.round(m * 60) + " s" : m + " min" })))
    }

    QC.ScrollView {
        anchors.fill: parent
        contentWidth: availableWidth
        clip: true

        Column {
            id: list
            width: parent.width
            spacing: 12

            // ── Idle ──────────────────────────────────────────────────────────
            PowerCard {
                title: Translation.tr("While nobody touches the computer")
                about: SessionService.keepAwake ? Translation.tr("The computer is kept awake: nothing happens until that is let go")
                     : IdleService.idle ? Translation.tr("Idle now")
                     : Translation.tr("Applications that play a video or hold a call keep the screen on")
                control: PillButton {
                    glyph: IdleService.enabled ? "󰒲" : "󰒳"
                    text: IdleService.enabled ? "On" : "Off"
                    on: IdleService.enabled
                    onClicked: IdleService.set("enabled", !IdleService.enabled)
                }

                PowerRow {
                    label: Translation.tr("Dim the screen after")
                    Segments { options: root._minutes([1, 2.5, 5, 10]); current: IdleService.dim; onChosen: id => IdleService.set("dim", id) }
                }
                PowerRow {
                    label: Translation.tr("Lock after")
                    Segments { options: root._minutes([2, 5, 10, 15, 30]); current: IdleService.lock; onChosen: id => IdleService.set("lock", id) }
                }
                PowerRow {
                    label: Translation.tr("Screens off after")
                    Segments { options: root._minutes([3, 5.5, 10, 15, 30]); current: IdleService.screenOff; onChosen: id => IdleService.set("screenOff", id) }
                }
                PowerRow {
                    label: Translation.tr("Locked, screens off after")
                    Segments { options: root._minutes([0.25, 0.5, 1, 2]); current: IdleService.lockedScreenOff; onChosen: id => IdleService.set("lockedScreenOff", id) }
                }
                PowerRow {
                    label: Translation.tr("Suspend after")
                    Segments { options: root._minutes([10, 15, 30, 60]); current: IdleService.suspend; onChosen: id => IdleService.set("suspend", id) }
                }
                PowerRow {
                    label: Translation.tr("Suspend on mains too")
                    PillButton {
                        glyph: IdleService.suspendOnMains ? "󰚥" : "󰂃"
                        text: IdleService.suspendOnMains ? "Yes" : "On battery only"
                        on: IdleService.suspendOnMains
                        onClicked: IdleService.set("suspendOnMains", !IdleService.suspendOnMains)
                    }
                }
                PowerNote {
                    text: Translation.tr("The session locks before the computer sleeps, however it is put to sleep.")
                }
            }

            // ── Keep awake ────────────────────────────────────────────────────
            PowerCard {
                visible: SessionService.ready
                title: Translation.tr("Keep awake")
                about: Translation.tr("Nothing dims, locks or sleeps by itself while it is on.")
                control: PillButton {
                    glyph: SessionService.keepAwake ? "󰅶" : "󰛊"
                    text: SessionService.keepAwake ? "Kept awake" : "Keep awake"
                    on: SessionService.keepAwake
                    onClicked: SessionService.setKeepAwake(!SessionService.keepAwake)
                }

                PowerNote {
                    text: SessionService.inhibitors.length === 0 ? Translation.tr("Nothing holds the host back now.")
                        : Translation.tr("Holding the host back") + " · " + SessionService.inhibitors.length
                }
                Repeater {
                    model: SessionService.inhibitors
                    delegate: Text {
                        required property var modelData
                        width: parent ? parent.width : 0
                        elide: Text.ElideRight
                        text: (modelData.mode === "block" ? "󰒲  " : "󰔟  ") + modelData.who + " · " + modelData.what.replace(/:/g, ", ")
                              + " · " + modelData.why
                        color: modelData.mode === "block" ? Theme.widget.textColor : Theme.widget.textColorDim
                        font.family: Theme.glass.enabled ? Theme.glass.mono : Theme.widget.fontFamily
                        font.pixelSize: Theme.widget.fontSizeSmall
                    }
                }
            }

            // ── Battery ───────────────────────────────────────────────────────
            PowerCard {
                visible: Battery.profiles.length > 0 || (Battery.chargeLimit !== null && Battery.chargeLimit.supported)
                title: Translation.tr("Battery")
                about: Battery.present ? Translation.tr("The power profile, and how far the battery charges.")
                                       : Translation.tr("The power profile.")

                PowerRow {
                    visible: Battery.profiles.length > 0
                    label: Translation.tr("Profile")
                    Segments {
                        options: ["power-saver", "balanced", "performance"].filter(p => Battery.profiles.includes(p))
                            .map(p => ({ "id": p, "label": ({ "power-saver": "Saver", "balanced": "Balanced", "performance": "Performance" })[p] }))
                        current: Battery.profile
                        onChosen: id => Battery.setProfile(id)
                    }
                }
                PowerRow {
                    visible: Battery.profiles.includes("power-saver") && Battery.present
                    label: Translation.tr("Saver on battery")
                    PillButton {
                        text: Battery.saverOnBattery ? "On" : "Off"
                        on: Battery.saverOnBattery
                        onClicked: Battery.setSaverOnBattery(!Battery.saverOnBattery)
                    }
                }
                PowerRow {
                    visible: Battery.chargeLimit !== null && Battery.chargeLimit.supported
                    label: Translation.tr("Charge limit")
                           + (Battery.chargeLimit && Battery.chargeLimit.end > 0 ? " · " + Battery.chargeLimit.start + "–" + Battery.chargeLimit.end + "%" : "")
                    PillButton {
                        text: Battery.chargeLimit && Battery.chargeLimit.enabled ? "On" : "Off"
                        on: Battery.chargeLimit !== null && Battery.chargeLimit.enabled
                        onClicked: Battery.setChargeLimit(!(Battery.chargeLimit && Battery.chargeLimit.enabled))
                    }
                }
                PowerNote {
                    visible: Battery.profilesNote !== ""
                    text: "󰀦  " + Translation.tr("Performance held back") + ": " + Battery.profilesNote
                    color: Theme.widget.colorWarn
                }
                PowerNote {
                    visible: Battery.lastError !== ""
                    text: "󰀨  " + Battery.lastError
                    color: Theme.widget.colorCritical
                }
            }
        }
    }
}
