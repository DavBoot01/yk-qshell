pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls.Basic as QC

import qs.themes
import qs.services
import qs.modules.bluetooth

// ProfilesView — every saved profile, the active first, then the last used (NetworkPanel, view Profiles).
// One opened at a time: its settings as the manager holds them, and the form of what can be changed of it.
// Forgetting asks twice.
Item {
    id: root

    property string _open: ""
    property var _settings: null
    property string _forgetting: ""

    function _openProfile(uuid: string): void {
        root._forgetting = ""
        if (root._open === uuid) {
            root._open = ""
            return
        }
        root._open = uuid
        root._settings = null
        NetworkSettings.profile(uuid, s => { if (root._open === uuid) root._settings = s })
    }

    function _ago(unix: real): string {
        if (!unix) return Translation.tr("never used")
        const s = Math.max(0, Date.now() / 1000 - unix)
        if (s < 3600) return Math.round(s / 60) + " min " + Translation.tr("ago")
        if (s < 86400) return Math.round(s / 3600) + " h " + Translation.tr("ago")
        return Qt.formatDate(new Date(unix * 1000), "d MMM yyyy")
    }

    // The addresses of an IP section, as text.
    function _addresses(sec: var): string {
        if (!sec) return "—"
        const a = (sec["address-data"] ?? []).map(x => x.address + "/" + x.prefix)
        return a.length > 0 ? a.join(", ") : "—"
    }
    function _dns(sec: var): string {
        if (!sec) return "—"
        const d = (sec["dns-data"] ?? []).concat(Array.isArray(sec.dns) && typeof sec.dns[0] === "string" ? sec.dns : [])
        return d.length > 0 ? d.join(", ") : Translation.tr("from the network")
    }

    QC.ScrollView {
        id: scroll
        anchors.fill: parent
        clip: true
        QC.ScrollBar.horizontal.policy: QC.ScrollBar.AlwaysOff

        Column {
            id: list
            width: scroll.availableWidth
            spacing: 4

            Text {
                visible: NetworkSettings.profiles.length === 0
                text: Translation.tr("No profile is saved")
                color: Theme.widget.textColorDim
                font.family: Theme.widget.fontFamily
                font.pixelSize: Theme.widget.fontSizeSmall
            }

            Repeater {
                model: NetworkSettings.profiles
                delegate: Rectangle {
                    id: card
                    required property var modelData
                    readonly property var p: modelData
                    readonly property bool opened: root._open === p.uuid
                    readonly property var s: opened ? root._settings : null
                    readonly property var conn: s ? (s.connection ?? {}) : ({})

                    width: list.width - 8
                    height: cardColumn.implicitHeight + 14
                    radius: Theme.rounding.button * 2
                    color: opened ? Theme.launcher.searchBackground : cardHover.containsMouse ? Theme.widget.hoverBackground : "transparent"

                    MouseArea {
                        id: cardHover
                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: root._openProfile(card.p.uuid)
                    }

                    Column {
                        id: cardColumn
                        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 7; leftMargin: 12; rightMargin: 12 }
                        spacing: 8

                        Item {
                            width: parent.width
                            height: 32
                            Text {
                                id: glyph
                                anchors { left: parent.left; verticalCenter: parent.verticalCenter }
                                width: 28
                                text: Glyphs.kind(card.p.kind)
                                color: card.p.active_on ? Theme.colors.primary : Theme.widget.textColorDim
                                font.family: Theme.widget.fontFamily
                                font.pixelSize: Theme.widget.fontSize + 2
                            }
                            Column {
                                anchors { left: glyph.right; leftMargin: 6; right: side.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
                                Text {
                                    width: parent.width
                                    elide: Text.ElideRight
                                    text: card.p.id
                                    color: Theme.widget.textColor
                                    font.family: Theme.widget.fontFamily
                                    font.pixelSize: Theme.widget.fontSizeSmall
                                    font.bold: !!card.p.active_on
                                }
                                Text {
                                    width: parent.width
                                    elide: Text.ElideRight
                                    text: Translation.tr(Glyphs.kindName(card.p.kind)) + (card.p.security ? " · " + card.p.security.toUpperCase() : "")
                                          + " · " + (card.p.autoconnect ? Translation.tr("connects on its own") : Translation.tr("by hand"))
                                    color: Theme.widget.textColorDim
                                    font.family: Theme.widget.fontFamily
                                    font.pixelSize: Theme.widget.fontSizeSmall - 1
                                }
                            }
                            Text {
                                id: side
                                anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                                text: card.p.active_on ? Translation.tr("Active on") + " " + card.p.active_on : root._ago(card.p.last_used_unix)
                                color: card.p.active_on ? Theme.colors.primary : Theme.widget.textColorDim
                                font.family: Theme.widget.fontFamily
                                font.pixelSize: Theme.widget.fontSizeSmall - 1
                            }
                        }

                        Text {
                            visible: card.opened && card.s === null
                            text: Translation.tr("Reading the profile…")
                            color: Theme.widget.textColorDim
                            font.family: Theme.widget.fontFamily
                            font.pixelSize: Theme.widget.fontSizeSmall - 1
                        }

                        // What the manager holds.
                        Grid {
                            visible: card.s !== null
                            columns: 2
                            columnSpacing: 16
                            rowSpacing: 3
                            Repeater {
                                model: card.s ? [
                                    ["Interface", card.conn["interface-name"] ?? Translation.tr("any")],
                                    ["IPv4", (card.s.ipv4?.method ?? "—") + (card.s.ipv4?.method === "manual" ? "  " + root._addresses(card.s.ipv4) : "")],
                                    ["Gateway", card.s.ipv4?.gateway ?? "—"],
                                    ["DNS", root._dns(card.s.ipv4)],
                                    ["IPv6", (card.s.ipv6?.method ?? "—") + (card.s.ipv6?.method === "manual" ? "  " + root._addresses(card.s.ipv6) : "")],
                                    ["Wi-Fi", card.s["802-11-wireless"] ? (card.s["802-11-wireless"].mode ?? "infrastructure") + (card.s["802-11-wireless"].band ? " · " + card.s["802-11-wireless"].band : "") : "—"],
                                    ["UUID", card.p.uuid]
                                ].reduce((a, b) => a.concat(b), []) : []
                                delegate: Text {
                                    required property string modelData
                                    required property int index
                                    text: index % 2 === 0 ? Translation.tr(modelData) : modelData
                                    color: index % 2 === 0 ? Theme.widget.textColorDim : Theme.widget.textColor
                                    font.family: Theme.widget.fontFamily
                                    font.pixelSize: Theme.widget.fontSizeSmall - 1
                                }
                            }
                        }

                        // What can be changed.
                        Column {
                            id: form
                            visible: card.s !== null
                            width: parent.width
                            spacing: 8

                            property bool autoconnect: card.p.autoconnect
                            property int priority: card.conn["autoconnect-priority"] ?? 0
                            property string metered: ({ 1: "yes", 2: "no", 3: "yes", 4: "no" })[card.conn.metered ?? 0] ?? "unknown"
                            property bool ipv6: (card.s?.ipv6?.method ?? "auto") !== "disabled"

                            Row {
                                spacing: 8
                                Field { id: name; width: 220; label: "Name"; text: card.p.id }
                                Field {
                                    id: pass
                                    width: 200
                                    visible: card.p.kind === "wifi" && card.p.security && card.p.security !== "open" && card.p.security !== "wpa-eap"
                                    label: "New passphrase"
                                    hint: Translation.tr("unchanged")
                                    secret: true
                                }
                            }
                            Flow {
                                width: parent.width
                                spacing: 6
                                PillButton { glyph: "󰁪"; text: "Connects on its own"; on: form.autoconnect; onClicked: form.autoconnect = !form.autoconnect }
                                PillButton { text: "Priority −"; onClicked: form.priority -= 1 }
                                Text {
                                    height: 28
                                    verticalAlignment: Text.AlignVCenter
                                    text: form.priority
                                    color: Theme.widget.textColor
                                    font.family: Theme.widget.fontFamily
                                    font.pixelSize: Theme.widget.fontSizeSmall
                                    font.bold: true
                                }
                                PillButton { text: "+"; onClicked: form.priority += 1 }
                                PillButton { glyph: "󰕥"; text: "IPv6"; on: form.ipv6; onClicked: form.ipv6 = !form.ipv6 }
                            }
                            Row {
                                spacing: 6
                                Text {
                                    height: 28
                                    verticalAlignment: Text.AlignVCenter
                                    text: Translation.tr("Metered")
                                    color: Theme.widget.textColorDim
                                    font.family: Theme.widget.fontFamily
                                    font.pixelSize: Theme.widget.fontSizeSmall
                                }
                                Repeater {
                                    model: [["unknown", "Guess"], ["yes", "Yes"], ["no", "No"]]
                                    delegate: PillButton {
                                        required property var modelData
                                        text: modelData[1]
                                        on: form.metered === modelData[0]
                                        onClicked: form.metered = modelData[0]
                                    }
                                }
                            }
                            Flow {
                                width: parent.width
                                spacing: 6
                                PillButton {
                                    glyph: "󰄬"
                                    text: "Save"
                                    onClicked: {
                                        const patch = {}
                                        if (name.text.trim() !== "" && name.text.trim() !== card.p.id) patch.name = name.text.trim()
                                        if (form.autoconnect !== card.p.autoconnect) patch.autoconnect = form.autoconnect
                                        if (form.priority !== (card.conn["autoconnect-priority"] ?? 0)) patch.autoconnect_priority = form.priority
                                        const was = ({ 1: "yes", 2: "no", 3: "yes", 4: "no" })[card.conn.metered ?? 0] ?? "unknown"
                                        if (form.metered !== was) patch.metered = form.metered
                                        if (form.ipv6 !== ((card.s?.ipv6?.method ?? "auto") !== "disabled")) patch.ipv6_disabled = !form.ipv6
                                        if (pass.visible && pass.text.length >= 8) patch.password = pass.text
                                        pass.text = ""
                                        if (Object.keys(patch).length > 0)
                                            NetworkSettings.update(card.p.uuid, patch)
                                        root._open = ""
                                    }
                                }
                                PillButton {
                                    visible: !card.p.active_on
                                    glyph: "󰌘"
                                    text: "Activate"
                                    onClicked: NetworkSettings.activate(card.p.uuid, "")
                                }
                                PillButton {
                                    visible: !!card.p.active_on
                                    glyph: "󰌙"
                                    text: "Deactivate"
                                    onClicked: NetworkSettings.deactivate(card.p.uuid)
                                }
                                PillButton {
                                    glyph: "󰆴"
                                    text: root._forgetting === card.p.uuid ? "Forget it for good" : "Forget"
                                    danger: true
                                    onClicked: {
                                        if (root._forgetting === card.p.uuid) {
                                            NetworkSettings.forget(card.p.uuid)
                                            root._open = ""
                                            root._forgetting = ""
                                        } else {
                                            root._forgetting = card.p.uuid
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
