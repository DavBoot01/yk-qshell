pragma ComponentBehavior: Bound

import QtQuick

import qs.themes

// NetworkLine — the network in a line of the bar, as glass has it (Theme.glass): the link's glyph, the
// network's name, and what comes and goes.
//
// Bind from Network:
//   connected, type, ssid, wifiSignal, rxBytesPerSec, txBytesPerSec
Row {
    id: root

    property bool   connected:    false
    property string type:         "none"
    property string ssid:         ""
    property int    wifiSignal:   0
    property int    rxBytesPerSec: 0
    property int    txBytesPerSec: 0

    spacing: 8

    readonly property string _icon:
        !root.connected            ? "󰤮" :
        root.type === "ethernet"   ? "󰈀" :
        root.type !== "wifi"       ? "󰤮" :
        root.wifiSignal >= 75      ? "󰤨" :
        root.wifiSignal >= 50      ? "󰤥" :
        root.wifiSignal >= 25      ? "󰤢" :
                                     "󰤟"
    // Cyan while the link is good; the warning and critical colours as a Wi-Fi signal fades.
    readonly property color _iconColor:
        !root.connected                                ? Theme.widget.textColorDim :
        root.type !== "wifi" || root.wifiSignal >= 50  ? Theme.glass.cyan :
        root.wifiSignal >= 25                          ? Theme.widget.colorWarn :
                                                         Theme.widget.colorCritical

    function _rate(bps: real): string {
        if (bps >= 1048576) return (bps / 1048576).toFixed(1) + " MB/s"
        if (bps >= 1024)    return (bps / 1024).toFixed(1) + " KB/s"
        return bps + " B/s"
    }

    Text {
        anchors.verticalCenter: parent.verticalCenter
        text: root._icon
        color: root._iconColor
        font.family: Theme.glass.mono
        font.pixelSize: 16
    }
    Text {
        anchors.verticalCenter: parent.verticalCenter
        text: !root.connected ? "—" : root.ssid !== "" ? root.ssid : root.type
        color: root.connected ? Theme.widget.textColor : Theme.widget.textColorDim
        font.family: Theme.glass.sans
        font.pixelSize: Theme.widget.fontSize + 1
        font.weight: Font.DemiBold
    }
    Text {
        anchors.verticalCenter: parent.verticalCenter
        visible: root.connected
        text: "↓ " + root._rate(root.rxBytesPerSec) + "  ↑ " + root._rate(root.txBytesPerSec)
        color: Theme.widget.textColorDim
        font.family: Theme.glass.mono
        font.pixelSize: Theme.widget.fontSizeSmall + 1
    }
}
