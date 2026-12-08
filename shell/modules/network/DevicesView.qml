pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls.Basic as QC

import qs.themes
import qs.services
import qs.modules.bluetooth

// DevicesView — the radios, and every device the manager knows with its state; one opened at a time, to its
// addresses and its actions (NetworkPanel, view Devices).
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
            color: root._r && root._r.connectivity === "full" ? Theme.widget.textColorDim : Theme.widget.colorWarn
            font.family: Theme.widget.fontFamily
            font.pixelSize: Theme.widget.fontSizeSmall
        }
    }

    // ── The devices ───────────────────────────────────────────────────────────
    QC.ScrollView {
        id: scroll
        anchors { top: radios.bottom; topMargin: 12; left: parent.left; right: parent.right; bottom: parent.bottom }
        clip: true
        QC.ScrollBar.horizontal.policy: QC.ScrollBar.AlwaysOff

        Column {
            id: list
            width: scroll.availableWidth
            spacing: 6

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

                    width: list.width - 8
                    height: cardColumn.implicitHeight + 16
                    radius: Theme.rounding.button * 2
                    color: opened ? Theme.launcher.searchBackground : cardHover.containsMouse ? Theme.widget.hoverBackground : "transparent"

                    MouseArea {
                        id: cardHover
                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: root._open = card.opened ? "" : card.d.name
                    }

                    Column {
                        id: cardColumn
                        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 8; leftMargin: 12; rightMargin: 12 }
                        spacing: 8

                        // Its name, kind and state.
                        Item {
                            width: parent.width
                            height: 34
                            Text {
                                id: kindGlyph
                                anchors { left: parent.left; verticalCenter: parent.verticalCenter }
                                width: 28
                                text: Glyphs.kind(card.d.kind)
                                color: card.level === 2 ? Theme.colors.primary : Theme.widget.textColorDim
                                font.family: Theme.widget.fontFamily
                                font.pixelSize: Theme.widget.fontSize + 2
                            }
                            Column {
                                anchors { left: kindGlyph.right; leftMargin: 6; right: stateText.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
                                Text {
                                    width: parent.width
                                    elide: Text.ElideRight
                                    text: card.d.name + (card.d.connection ? "  ·  " + card.d.connection : "")
                                    color: Theme.widget.textColor
                                    font.family: Theme.widget.fontFamily
                                    font.pixelSize: Theme.widget.fontSizeSmall
                                    font.bold: card.level === 2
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
                            Text {
                                id: stateText
                                anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                                text: Translation.tr(Glyphs.stateName(card.d.state))
                                color: card.level === 2 ? Theme.colors.primary : card.level === 3 ? Theme.widget.colorCritical
                                     : card.level === 1 ? Theme.widget.colorWarn : Theme.widget.textColorDim
                                font.family: Theme.widget.fontFamily
                                font.pixelSize: Theme.widget.fontSizeSmall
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
