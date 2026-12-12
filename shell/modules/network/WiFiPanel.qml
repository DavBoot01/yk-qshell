pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls.Basic as QC

import qs.themes
import qs.services
import qs.widgets

// WiFiPanel — every network device with its state, then the Wi-Fi networks in range.
//
// Below the devices, the VPNs — WireGuard and the manager's VPN profiles —, each switched up and down; a
// VPN's file is imported in the network manager.
//
// Reads NetworkSettings.devices for the devices, WiFiService.networks for the list and Network.ssid for
// current status. A tap joins a network; a secured one not saved opens the network manager on its
// passphrase. Settings… opens the network manager.
//
// As glass has it (Theme.glass): the devices and the VPNs each a card (Card), their states as tinted
// pills, the buttons sunk into the glass, the networks under a heading as cards of their own.
Item {
    id: root

    // Its panel's page shown, the panel open (PageStack tells it): the service flows meanwhile.
    property bool shown: false
    Binding {
        target: WiFiService
        property: "pageShown"
        value: true
        when: root.shown
        restoreMode: Binding.RestoreBindingOrValue
    }
    Binding {
        target: NetworkSettings
        property: "wifiPageShown"
        value: true
        when: root.shown
        restoreMode: Binding.RestoreBindingOrValue
    }

    // A VPN's file, imported in the network manager.
    function _importVpn(): void {
        NetworkSettings.view = "profiles"
        NetworkSettings.importing = true
        NetworkMenu.open(NetworkMenu.focusedScreen(), "profiles")
    }

    implicitWidth:  parent ? parent.width  : 0
    implicitHeight: parent ? parent.height : 0

    // The height the page needs, for the panel to fit it: the list whole.
    readonly property real preferredHeight: networks.y + networkList.implicitHeight + 6

    // ── Header row: current connection + scan button ──────────────────────────
    Row {
        id: header
        anchors { top: parent.top; left: parent.left; right: parent.right }
        height: Theme.glass.enabled ? 38 : 32
        spacing: 8

        // Connection status summary
        Text {
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width - scanBtn.width - settingsBtn.width - 2 * parent.spacing
            text: Network.connected
                ? (Network.type === "wifi"
                    ? "󰖩  " + Network.ssid
                    : "󰈀  Ethernet")
                : "󰤮  Not connected"
            color:          Network.connected
                ? Theme.widget.textColor
                : Theme.widget.textColorDim
            font.family:    Theme.glass.enabled ? Theme.glass.sans : Theme.widget.fontFamily
            font.pixelSize: Theme.glass.enabled ? 15 : Theme.widget.fontSize
            font.bold:      Theme.glass.enabled
            elide:          Text.ElideRight
        }

        // The network manager
        Rectangle {
            id: settingsBtn
            width: Theme.glass.enabled ? 36 : 30
            height: Theme.glass.enabled ? 36 : 28
            anchors.verticalCenter: parent.verticalCenter
            radius: Theme.glass.enabled ? 11 : Theme.rounding.button
            color: Theme.glass.enabled ? (settingsHover.containsMouse ? Theme.widget.hoverBackground : Theme.widget.subtleBackground)
                 : settingsHover.containsMouse ? Theme.widget.activeBackground : Theme.widget.hoverBackground
            border.width: Theme.glass.enabled ? 1 : 0
            border.color: Theme.glass.wellBorder
            Text {
                anchors.centerIn: parent
                text: "󰒓"
                color: Theme.widget.textColor
                font.family: Theme.widget.fontFamily
                font.pixelSize: Theme.widget.fontSizeSmall
            }
            MouseArea {
                id: settingsHover
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: NetworkMenu.open(NetworkMenu.focusedScreen(), "devices")
            }
        }

        // Scan button
        Rectangle {
            id: scanBtn
            width:  Theme.glass.enabled ? 80 : 70
            height: Theme.glass.enabled ? 36 : 28
            anchors.verticalCenter: parent.verticalCenter
            radius: Theme.glass.enabled ? 11 : Theme.rounding.button
            border.width: Theme.glass.enabled ? 1 : 0
            border.color: Theme.glass.wellBorder
            color: Theme.glass.enabled && !scanHover.containsMouse ? Theme.widget.subtleBackground
                 : WiFiService.scanning
                ? Theme.widget.subtleBackground
                : scanHover.containsMouse
                    ? Theme.widget.activeBackground
                    : Theme.widget.hoverBackground

            Behavior on color { ColorAnimation { duration: Theme.animation.duration } }

            Row {
                anchors.centerIn: parent
                spacing: 4

                Text {
                    text:           WiFiService.scanning ? "󰑓" : "󰑐"
                    color:          WiFiService.scanning
                        ? Theme.widget.textColorDim
                        : Theme.widget.textColor
                    font.family:    Theme.widget.fontFamily
                    font.pixelSize: Theme.widget.fontSizeSmall
                    anchors.verticalCenter: parent.verticalCenter

                    RotationAnimation on rotation {
                        running:  WiFiService.scanning
                        from:     0; to: 360
                        duration: 1000; loops: Animation.Infinite
                    }
                }

                Text {
                    text:           Translation.tr("Scan")
                    color:          WiFiService.scanning
                        ? Theme.widget.textColorDim
                        : Theme.widget.textColor
                    font.family:    Theme.widget.fontFamily
                    font.pixelSize: Theme.widget.fontSizeSmall
                    anchors.verticalCenter: parent.verticalCenter
                }
            }

            MouseArea {
                id: scanHover
                anchors.fill: parent
                hoverEnabled: true
                cursorShape:  Qt.PointingHandCursor
                enabled:      !WiFiService.scanning
                onClicked:    WiFiService.scan()
            }
        }
    }

    // ── Error banner ──────────────────────────────────────────────────────────
    Rectangle {
        id: errorBanner
        anchors { top: header.bottom; left: parent.left; right: parent.right }
        anchors.topMargin: 6
        height: visible ? 30 : 0
        visible: WiFiService.connectError !== ""
        radius: Theme.rounding.button
        color: Qt.rgba(
            Theme.widget.colorCritical.r,
            Theme.widget.colorCritical.g,
            Theme.widget.colorCritical.b, 0.15)

        Text {
            anchors { left: parent.left; leftMargin: 10; verticalCenter: parent.verticalCenter }
            text:           "󰀨  " + WiFiService.connectError
            color:          Theme.widget.colorCritical
            font.family:    Theme.widget.fontFamily
            font.pixelSize: Theme.widget.fontSizeSmall
            elide:          Text.ElideRight
            width:          parent.width - 16
        }
    }

    // ── Every device, with its state ──────────────────────────────────────────
    Column {
        id: devices
        anchors { top: errorBanner.bottom; topMargin: Theme.glass.enabled ? 12 : 6; left: parent.left; right: parent.right }
        spacing: Theme.glass.enabled ? 10 : 1

        Card {
        width: devices.width
        visible: NetworkSettings.devices.length > 0 || !Theme.glass.enabled
        padding: Theme.glass.enabled ? 6 : 0
        Column {
        width: parent.width
        spacing: 1
        Repeater {
            model: NetworkSettings.devices
            delegate: Item {
                id: dev
                required property var modelData
                readonly property int level: Glyphs.stateLevel(modelData.state)
                width: parent.width
                height: Theme.glass.enabled ? 36 : 22
                // Glass: the state's colour, in its pill — connected the OK colour.
                readonly property color ink: dev.level === 2 ? (Theme.glass.enabled ? Theme.widget.colorOk : Theme.colors.primary)
                    : dev.level === 3 ? Theme.widget.colorCritical
                    : dev.level === 1 ? Theme.widget.colorWarn : Theme.widget.textColorDim
                Text {
                    id: devGlyph
                    anchors { left: parent.left; leftMargin: Theme.glass.enabled ? 10 : 6; verticalCenter: parent.verticalCenter }
                    width: 22
                    text: Glyphs.kind(dev.modelData.kind)
                    color: dev.level === 2 ? Theme.colors.primary : Theme.widget.textColorDim
                    font.family: Theme.widget.fontFamily
                    font.pixelSize: Theme.widget.fontSizeSmall
                }
                Text {
                    anchors { left: devGlyph.right; leftMargin: 6; right: devState.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
                    elide: Text.ElideRight
                    text: dev.modelData.name + (dev.modelData.connection && dev.modelData.connection !== dev.modelData.name ? "  ·  " + dev.modelData.connection : "")
                    color: Theme.widget.textColor
                    font.family: Theme.glass.enabled ? Theme.glass.mono : Theme.widget.fontFamily
                    font.pixelSize: Theme.widget.fontSizeSmall
                }
                Rectangle {
                    id: devState
                    anchors { right: parent.right; rightMargin: Theme.glass.enabled ? 8 : 6; verticalCenter: parent.verticalCenter }
                    width: stateText.implicitWidth + (Theme.glass.enabled ? 18 : 0)
                    height: stateText.implicitHeight + (Theme.glass.enabled ? 6 : 0)
                    radius: 8
                    color: Theme.glass.enabled ? Qt.rgba(dev.ink.r, dev.ink.g, dev.ink.b, dev.level === 0 ? 0.08 : 0.12) : "transparent"
                    Text {
                        id: stateText
                        anchors.centerIn: parent
                        text: Translation.tr(Glyphs.stateName(dev.modelData.state))
                        color: dev.ink
                        font.family: Theme.widget.fontFamily
                        font.pixelSize: Theme.widget.fontSizeSmall - 1
                        font.bold: Theme.glass.enabled
                    }
                }
            }
        }

        }
        }

        // ── VPN: each one up and down; a file imported in the manager ────────
        Card {
        width: devices.width
        padding: Theme.glass.enabled ? 8 : 0
        Column {
        width: parent.width
        spacing: 1
        Item {
            width: parent.width
            height: Theme.glass.enabled ? 30 : 24
            Text {
                anchors { left: parent.left; leftMargin: 6; verticalCenter: parent.verticalCenter }
                text: "󰦝  " + Translation.tr("VPN")
                color: Theme.widget.textColor
                font.family: Theme.widget.fontFamily
                font.pixelSize: Theme.widget.fontSizeSmall
                font.bold: true
            }
            Text {
                anchors { right: parent.right; rightMargin: 6; verticalCenter: parent.verticalCenter }
                visible: !Theme.glass.enabled
                text: "󰈔  " + Translation.tr("Import…")
                color: Theme.colors.primary
                font.family: Theme.widget.fontFamily
                font.pixelSize: Theme.widget.fontSizeSmall - 1
                TapHandler {
                    cursorShape: Qt.PointingHandCursor
                    onTapped: root._importVpn()
                }
            }
            PillButton {
                anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                visible: Theme.glass.enabled
                glyph: "󰈔"
                text: "Import…"
                on: true
                onClicked: root._importVpn()
            }
        }
        Text {
            visible: NetworkSettings.vpns.length === 0
            leftPadding: 34
            text: Translation.tr("No VPN: import a WireGuard or OpenVPN file")
            color: Theme.widget.textColorDim
            font.family: Theme.widget.fontFamily
            font.pixelSize: Theme.widget.fontSizeSmall - 1
        }
        Repeater {
            model: NetworkSettings.vpns
            delegate: Item {
                id: vpn
                required property var modelData
                readonly property bool up: !!modelData.active_on
                width: parent.width
                height: 26
                Text {
                    anchors { left: parent.left; leftMargin: 34; right: vpnSwitch.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
                    elide: Text.ElideRight
                    text: vpn.modelData.id + "  ·  " + (vpn.modelData.kind === "wireguard" ? "WireGuard" : "VPN")
                    color: vpn.up ? Theme.colors.primary : Theme.widget.textColor
                    font.family: Theme.widget.fontFamily
                    font.pixelSize: Theme.widget.fontSizeSmall
                }
                Rectangle {
                    id: vpnSwitch
                    anchors { right: parent.right; rightMargin: 6; verticalCenter: parent.verticalCenter }
                    width: 34; height: 18; radius: 9
                    color: vpn.up ? Theme.colors.primary : Theme.colors.outline
                    Rectangle {
                        width: 14; height: 14; radius: 7
                        anchors.verticalCenter: parent.verticalCenter
                        x: vpn.up ? parent.width - width - 2 : 2
                        color: Theme.widget.textColor
                        Behavior on x { NumberAnimation { duration: 120 } }
                    }
                    TapHandler {
                        cursorShape: Qt.PointingHandCursor
                        onTapped: NetworkSettings.toggleVpn(vpn.modelData.uuid)
                    }
                }
            }
        }

        }
        }

        Rectangle {
            visible: NetworkSettings.devices.length > 0 && !Theme.glass.enabled
            width: devices.width
            height: 1
            color: Theme.colors.outline
            opacity: 0.5
        }
    }

    // ── Network list ──────────────────────────────────────────────────────────
    QC.ScrollView {
        id: networks
        anchors {
            top:    devices.bottom
            left:   parent.left
            right:  parent.right
            bottom: parent.bottom
        }
        anchors.topMargin: errorBanner.visible ? 6 : 6
        clip: true

        // Hide the scrollbar chrome
        QC.ScrollBar.vertical.policy: QC.ScrollBar.AsNeeded
        QC.ScrollBar.horizontal.policy: QC.ScrollBar.AlwaysOff

        Column {
            id: networkList
            width: networks.availableWidth
            spacing: Theme.glass.enabled ? 8 : 2

            Text {
                visible: Theme.glass.enabled
                leftPadding: 4
                text: Translation.tr("Networks")
                color: Theme.widget.textColorDim
                font.family: Theme.glass.sans
                font.pixelSize: Theme.widget.fontSizeSmall
                font.bold: true
                font.capitalization: Font.AllUppercase
                font.letterSpacing: 0.9
            }

            Repeater {
                model: WiFiService.networks

                delegate: NetworkListItem {
                    required property var modelData
                    width:    parent ? parent.width : 0
                    ssid:     modelData.ssid
                    signal:   modelData.signal
                    security: modelData.security
                    active:   modelData.active
                    // A secured network with no saved profile needs its passphrase: the manager asks it.
                    onConnectRequested: ssid => {
                        if (!modelData.active && modelData.security !== "none" && !WiFiService.saved.includes(ssid))
                            NetworkMenu.join(ssid, NetworkMenu.focusedScreen())
                        else
                            WiFiService.connect(ssid, "")
                    }
                }
            }

            // Empty state
            Text {
                visible: WiFiService.networks.length === 0 && !WiFiService.scanning
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                text:           Translation.tr("No networks found")
                color:          Theme.widget.textColorDim
                font.family:    Theme.widget.fontFamily
                font.pixelSize: Theme.widget.fontSize
                topPadding:     20
            }

            Text {
                visible: WiFiService.scanning
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                text:           Translation.tr("Scanning…")
                color:          Theme.widget.textColorDim
                font.family:    Theme.widget.fontFamily
                font.pixelSize: Theme.widget.fontSize
                topPadding:     20
            }
        }
    }
}
