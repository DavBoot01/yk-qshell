pragma ComponentBehavior: Bound

import QtQuick

import qs.themes
import qs.services
import qs.modules.bluetooth

// HotspotView — the host as an access point, through its Wi-Fi (NetworkPanel, view Hotspot): a name, a
// passphrase of 8 characters at least, a band. While it is up the Wi-Fi joins no other network.
Column {
    id: root
    spacing: 12

    property string band: "2.4"

    readonly property var _wifi: NetworkSettings.devices.find(d => d.kind === "wifi") ?? null
    readonly property var _hotspot: NetworkSettings.profiles.find(p => p.kind === "wifi" && p.active_on && /hotspot/i.test(p.id)) ?? null

    Text {
        width: root.width
        wrapMode: Text.WordWrap
        text: !root._wifi ? Translation.tr("This host has no Wi-Fi device to share its connection from.")
            : root._hotspot ? "󰀃  " + Translation.tr("The hotspot is up:") + " " + root._hotspot.id + " " + Translation.tr("on") + " " + root._hotspot.active_on
            : Translation.tr("Share this host's connection as a Wi-Fi network of its own. While the hotspot is up, the Wi-Fi joins no other network.")
        color: root._hotspot ? Theme.colors.primary : Theme.widget.textColorDim
        font.family: Theme.widget.fontFamily
        font.pixelSize: Theme.widget.fontSizeSmall
    }

    Row {
        spacing: 8
        enabled: root._wifi !== null
        Field { id: ssid; width: 220; label: "Network name"; text: "Hotspot" }
        Field { id: pass; width: 220; label: "Passphrase (8 characters at least)"; secret: !show.on }
        PillButton { id: show; anchors.bottom: parent.bottom; glyph: "󰈈"; text: "Show"; onClicked: on = !on }
    }

    Row {
        spacing: 6
        enabled: root._wifi !== null
        Text {
            height: 28
            verticalAlignment: Text.AlignVCenter
            text: Translation.tr("Band")
            color: Theme.widget.textColorDim
            font.family: Theme.widget.fontFamily
            font.pixelSize: Theme.widget.fontSizeSmall
        }
        PillButton { text: "2.4 GHz"; on: root.band === "2.4"; onClicked: root.band = "2.4" }
        PillButton { text: "5 GHz"; on: root.band === "5"; onClicked: root.band = "5" }
    }

    Row {
        spacing: 6
        PillButton {
            glyph: "󰀃"
            text: "Start"
            enabled: root._wifi !== null && ssid.text.trim() !== "" && pass.text.length >= 8
            onClicked: NetworkSettings.hotspotStart(ssid.text.trim(), pass.text, root.band)
        }
        PillButton {
            glyph: "󰅖"
            text: "Stop"
            danger: true
            enabled: root._wifi !== null
            onClicked: NetworkSettings.hotspotStop()
        }
    }
}
