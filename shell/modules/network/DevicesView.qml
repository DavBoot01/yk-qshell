pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls.Basic as QC

import qs.themes
import qs.services
import qs.widgets

// DevicesView — the radios, and every device the manager knows with its state; one opened at a time, to its
// addresses and its actions (NetworkPanel, view Devices).
//
// As glass has it (Theme.glass): the devices in a card sunk into the glass, each with its glyph in a tinted
// box and its state in a pill; the internet reachable in the OK colour.
Item {
    id: root

    // The device opened: its name, "" while none is.
    property string _open: ""
    // An Ethernet device's IPv4 being edited.
    property string _editing: ""

    readonly property var _r: NetworkSettings.radios

    // ── The radios ────────────────────────────────────────────────────────────
    Flow {
        id: radios
        anchors { top: parent.top; left: parent.left; right: parent.right }
        spacing: 6
        visible: root._r !== null

        PillButton {
            glyph: "󰛳"
            text: "Networking"
            on: !!root._r && root._r.networking
            onClicked: NetworkSettings.setRadio("networking", !(root._r && root._r.networking))
        }
        PillButton {
            glyph: root._r && root._r.wifi ? "󰖩" : "󰖪"
            text: root._r && !root._r.wifi_hardware ? "Wi-Fi (switched off)" : "Wi-Fi"
            on: !!root._r && root._r.wifi
            onClicked: NetworkSettings.setRadio("wifi", !(root._r && root._r.wifi))
        }
        PillButton {
            glyph: "󰄜"
            text: "Mobile"
            visible: NetworkSettings.devices.some(d => d.kind === "modem")
            on: !!root._r && root._r.wwan
            onClicked: NetworkSettings.setRadio("wwan", !(root._r && root._r.wwan))
        }
        Text {
            height: 28
            verticalAlignment: Text.AlignVCenter
            leftPadding: 8
            text: !root._r ? "" : ({
                "full": "󰄬  " + Translation.tr("The internet is reachable"),
                "limited": "󰀦  " + Translation.tr("Limited: the network, not the internet"),
                "portal": "󰀦  " + Translation.tr("A login page stands in the way"),
                "none": "󰅖  " + Translation.tr("No network")
            })[root._r.connectivity] ?? ""
            color: root._r && root._r.connectivity === "full" ? (Theme.glass.enabled ? Theme.widget.colorOk : Theme.widget.textColorDim)
                 : Theme.widget.colorWarn
            font.family: Theme.widget.fontFamily
            font.pixelSize: Theme.widget.fontSizeSmall
        }
    }

    // ── The devices ───────────────────────────────────────────────────────────
    // Glass: their card, as tall as they are while they fit.
    Well {
        visible: Theme.glass.enabled
        anchors { top: radios.bottom; topMargin: 12; left: parent.left; right: parent.right }
        height: Math.min(root.height - y, list.implicitHeight + 12)
        radius: 16
    }

    QC.ScrollView {
        id: scroll
        anchors { top: radios.bottom; topMargin: Theme.glass.enabled ? 18 : 12; left: parent.left; right: parent.right; bottom: parent.bottom
                  leftMargin: Theme.glass.enabled ? 6 : 0; rightMargin: Theme.glass.enabled ? 6 : 0; bottomMargin: Theme.glass.enabled ? 6 : 0 }
        clip: true
        QC.ScrollBar.horizontal.policy: QC.ScrollBar.AlwaysOff

        Column {
            id: list
            width: scroll.availableWidth
            spacing: Theme.glass.enabled ? 2 : 6

            Text {
                visible: NetworkSettings.devices.length === 0
                text: Translation.tr("The manager names no device")
                color: Theme.widget.textColorDim
                font.family: Theme.widget.fontFamily
                font.pixelSize: Theme.widget.fontSizeSmall
            }

            Repeater {
                model: NetworkSettings.devices
                delegate: Rectangle {
                    id: card
                    required property var modelData
                    readonly property var d: modelData
                    readonly property bool opened: root._open === d.name
                    readonly property int level: Glyphs.stateLevel(d.state)

                    // The state's colour: as glass has it, connected the OK colour.
                    readonly property color ink: level === 2 ? (Theme.glass.enabled ? Theme.widget.colorOk : Theme.colors.primary)
                        : level === 3 ? Theme.widget.colorCritical : level === 1 ? Theme.widget.colorWarn : Theme.widget.textColorDim

                    width: list.width - (Theme.glass.enabled ? 0 : 8)
                    height: cardColumn.implicitHeight + (Theme.glass.enabled ? 20 : 16)
                    radius: Theme.glass.enabled ? 12 : Theme.rounding.button * 2
                    color: opened ? (Theme.glass.enabled ? Theme.widget.hoverBackground : Theme.launcher.searchBackground)
                         : cardHover.containsMouse ? Theme.widget.hoverBackground : "transparent"

                    MouseArea {
                        id: cardHover
                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: root._open = card.opened ? "" : card.d.name
                    }

                    Column {
                        id: cardColumn
                        anchors { left: parent.left; right: parent.right; top: parent.top; margins: Theme.glass.enabled ? 10 : 8; leftMargin: 12; rightMargin: 12 }
                        spacing: 8

                        // Its name, kind and state.
                        Item {
                            width: parent.width
                            height: 34
                            Rectangle {
                                id: kindGlyph
                                anchors { left: parent.left; verticalCenter: parent.verticalCenter }
                                width: Theme.glass.enabled ? 36 : 28
                                height: Theme.glass.enabled ? 36 : 28
                                radius: 11
                                // Glass: a box tinted cyan while it works.
                                color: !Theme.glass.enabled ? "transparent"
                                     : card.level === 2 ? Qt.rgba(Theme.glass.cyan.r, Theme.glass.cyan.g, Theme.glass.cyan.b, 0.14)
                                     : Theme.widget.hoverBackground
                                Text {
                                    anchors.centerIn: Theme.glass.enabled ? parent : undefined
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: Glyphs.kind(card.d.kind)
                                    color: card.level === 2 ? (Theme.glass.enabled ? Theme.glass.cyan : Theme.colors.primary)
                                         : Theme.widget.textColorDim
                                    font.family: Theme.widget.fontFamily
                                    font.pixelSize: Theme.widget.fontSize + 2
                                }
                            }
                            Column {
                                anchors { left: kindGlyph.right; leftMargin: Theme.glass.enabled ? 14 : 6; right: stateText.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
                                spacing: Theme.glass.enabled ? 3 : 0
                                Text {
                                    width: parent.width
                                    elide: Text.ElideRight
                                    text: card.d.name + (card.d.connection ? "  ·  " + card.d.connection : "")
                                    color: Theme.widget.textColor
                                    font.family: Theme.glass.enabled ? Theme.glass.mono : Theme.widget.fontFamily
                                    font.pixelSize: Theme.widget.fontSizeSmall + (Theme.glass.enabled ? 1 : 0)
                                    font.bold: card.level === 2 || Theme.glass.enabled
                                }
                                Text {
                                    width: parent.width
                                    elide: Text.ElideRight
                                    text: Translation.tr(Glyphs.kindName(card.d.kind)) + (card.d.driver ? " · " + card.d.driver : "")
                                          + (card.d.ip4 ? " · " + card.d.ip4 : "")
                                    color: Theme.widget.textColorDim
                                    font.family: Theme.widget.fontFamily
                                    font.pixelSize: Theme.widget.fontSizeSmall - 1
                                }
                            }
                            Rectangle {
                                id: stateText
                                anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                                width: stateLabel.implicitWidth + (Theme.glass.enabled ? 20 : 0)
                                height: stateLabel.implicitHeight + (Theme.glass.enabled ? 8 : 0)
                                radius: 9
                                // Glass: the state in its pill.
                                color: Theme.glass.enabled ? Qt.rgba(card.ink.r, card.ink.g, card.ink.b, card.level === 0 ? 0.08 : 0.12) : "transparent"
                                Text {
                                    id: stateLabel
                                    anchors.centerIn: parent
                                    text: Translation.tr(Glyphs.stateName(card.d.state))
                                    color: card.ink
                                    font.family: Theme.widget.fontFamily
                                    font.pixelSize: Theme.widget.fontSizeSmall
                                    font.bold: Theme.glass.enabled
                                }
                            }
                        }

                        // Opened: its details.
                        Grid {
                            visible: card.opened
                            columns: 2
                            columnSpacing: 16
                            rowSpacing: 3
                            Repeater {
                                model: card.opened ? [
                                    ["MAC", card.d.mac || "—"],
                                    ["MTU", card.d.mtu ? String(card.d.mtu) : "—"],
                                    ["IPv4", card.d.ip4 || "—"],
                                    ["IPv6", card.d.ip6 || "—"],
                                    ["Gateway", card.d.gw || "—"],
                                    ["DNS", (card.d.dns ?? []).join(", ") || "—"],
                                    ["Speed", card.d.speed_mbps ? card.d.speed_mbps + " Mb/s" : "—"],
                                    ["Managed", card.d.managed ? Translation.tr("yes") + (card.d.autoconnect ? ", " + Translation.tr("connects on its own") : "") : Translation.tr("no")]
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

                        // Opened: its actions.
                        Flow {
                            visible: card.opened
                            width: parent.width
                            spacing: 6
                            PillButton {
                                visible: card.d.managed && card.level !== 2
                                glyph: "󰌘"
                                text: "Connect"
                                onClicked: NetworkSettings.deviceUp(card.d.name)
                            }
                            PillButton {
                                visible: card.d.managed && card.level >= 1
                                glyph: "󰌙"
                                text: "Disconnect"
                                danger: true
                                onClicked: NetworkSettings.deviceDown(card.d.name)
                            }
                            PillButton {
                                visible: card.d.connection_uuid !== null && card.d.connection_uuid !== undefined
                                glyph: "󰒓"
                                text: "Profile…"
                                onClicked: { NetworkSettings.view = "profiles" }
                            }
                            PillButton {
                                visible: card.d.kind === "ethernet" && card.d.managed
                                glyph: "󰩟"
                                text: "IPv4…"
                                on: root._editing === card.d.name
                                onClicked: root._editing = root._editing === card.d.name ? "" : card.d.name
                            }
                        }

                        // An Ethernet's IPv4: automatic, or an address of its own.
                        Column {
                            id: ipv4
                            visible: card.opened && root._editing === card.d.name
                            width: parent.width
                            spacing: 6
                            property bool manual: false
                            Row {
                                spacing: 6
                                PillButton { text: "Automatic (DHCP)"; on: !ipv4.manual; onClicked: ipv4.manual = false }
                                PillButton { text: "Manual"; on: ipv4.manual; onClicked: ipv4.manual = true }
                            }
                            Row {
                                visible: ipv4.manual
                                spacing: 8
                                Field { id: address; width: 160; label: "Address"; hint: "192.168.1.20" }
                                Field { id: prefix; width: 60; label: "Prefix"; hint: "24" }
                                Field { id: gateway; width: 150; label: "Gateway"; hint: "192.168.1.1" }
                                Field { id: dns; width: 180; label: "DNS"; hint: "1.1.1.1, 9.9.9.9" }
                            }
                            PillButton {
                                glyph: "󰄬"
                                text: "Apply"
                                onClicked: {
                                    const cfg = { "method": ipv4.manual ? "manual" : "auto" }
                                    if (ipv4.manual) {
                                        cfg.address = address.text.trim()
                                        cfg.prefix = parseInt(prefix.text) || 24
                                        if (gateway.text.trim() !== "") cfg.gateway = gateway.text.trim()
                                        cfg.dns = dns.text.split(/[ ,]+/).filter(x => x !== "")
                                    }
                                    NetworkSettings.applyEthernet(card.d.name, cfg)
                                    root._editing = ""
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
