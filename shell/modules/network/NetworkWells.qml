pragma ComponentBehavior: Bound

import QtQuick

import qs.themes
import qs.services
import qs.widgets

// NetworkWells — the network page as glass has it (Theme.glass), cards sunk into the panel (Well):
//   Connection   its glyph in a tinted box, its name, its kind and address, and for how long it is up; a
//                Wi-Fi's signal as bars
//   Download     what comes, now and over the last minute, and all that came since it is up, cyan
//   Upload       what goes, the same, in the accent
// The time up and the totals are the Plugin's (network 0.7.0 and on); without them, they are not shown.
// Each graph is scaled to the highest reading of its minute.
Column {
    id: root

    spacing: 12

    // A reading came: the graphs are drawn again.
    property int _revision: 0
    Connections {
        target: Network
        function onSampled(): void { root._revision++ }
    }

    readonly property bool _wifi: Network.type === "wifi"

    function _rate(bps: real): string {
        if (bps >= 1048576) return (bps / 1048576).toFixed(1) + " MB/s"
        if (bps >= 1024)    return (bps / 1024).toFixed(1) + " KB/s"
        return bps + " B/s"
    }

    function _bytes(n: real): string {
        if (n >= 1073741824) return (n / 1073741824).toFixed(2) + " GiB"
        if (n >= 1048576)    return (n / 1048576).toFixed(1) + " MiB"
        if (n >= 1024)       return (n / 1024).toFixed(0) + " KiB"
        return n + " B"
    }

    // For how long, from `since` (ms) to now: "2 d 3 h", "3 h 12 min", "12 min", "< 1 min".
    function _for(since: real): string {
        const minutes = Math.floor(Math.max(0, root._now - since) / 60000)
        if (minutes < 1)
            return "< 1 min"
        const h = Math.floor(minutes / 60), d = Math.floor(h / 24)
        if (d > 0)
            return d + " d " + (h % 24) + " h"
        if (h > 0)
            return h + " h " + (minutes % 60) + " min"
        return minutes + " min"
    }

    // Now, once a quarter minute while the page shows.
    property real _now: Date.now()
    Timer {
        interval: 15000
        repeat: true
        running: root.visible
        triggeredOnStart: true
        onTriggered: root._now = Date.now()
    }

    // A card's label, as the design's: small, bold, spaced, in capitals.
    component Label: Text {
        color: Theme.widget.textColorDim
        font.family: Theme.glass.sans
        font.pixelSize: Theme.widget.fontSizeSmall + 1
        font.weight: Font.DemiBold
        font.letterSpacing: 0.8
        font.capitalization: Font.AllUppercase
    }

    // What comes or goes: its label, its rate, its minute.
    component Traffic: Well {
        id: traffic
        property string label: ""
        property string glyph: ""
        property int rate: 0
        property var history: []
        property color ink: Theme.glass.cyan
        // All since the link is up; below 0, unknown.
        property real total: -1

        height: traffic.total >= 0 ? 140 : 116

        Label {
            x: 16; y: 16
            text: traffic.glyph + "  " + traffic.label
        }
        Text {
            anchors.right: parent.right
            anchors.rightMargin: 16
            y: 10
            text: root._rate(traffic.rate)
            color: traffic.ink
            font.family: Theme.glass.mono
            font.pixelSize: 20
            font.bold: true
        }
        HistoryGraph {
            x: 14
            width: parent.width - 28
            height: 52
            y: 44
            values: traffic.history
            span: 60
            revision: root._revision
            max: {
                void root._revision
                return Math.max(1024, ...traffic.history.slice(-60)) * 1.15
            }
            color: traffic.ink
            grid: false
            fillAlpha: 0.10
            lineWidth: 2
        }
        Text {
            visible: traffic.total >= 0
            x: 16
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 14
            text: Translation.tr("Total") + "  " + root._bytes(traffic.total)
            color: Theme.widget.textColorDim
            font.family: Theme.glass.mono
            font.pixelSize: Theme.widget.fontSizeSmall + 1
        }
    }

    // ── The connection ────────────────────────────────────────────────────────
    Well {
        width: parent.width
        height: 72

        Rectangle {
            id: box
            x: 16
            anchors.verticalCenter: parent.verticalCenter
            width: 40
            height: 40
            radius: 12
            readonly property color ink: Network.connected ? Theme.glass.cyan : Theme.widget.colorCritical
            color: Qt.rgba(ink.r, ink.g, ink.b, 0.14)
            Text {
                anchors.centerIn: parent
                text: !Network.connected ? "󰖪" : root._wifi ? "󰖩" : "󰈀"
                color: box.ink
                font.family: Theme.widget.fontFamily
                font.pixelSize: 20
            }
        }

        Column {
            anchors { left: box.right; leftMargin: 14; right: bars.left; rightMargin: 12; verticalCenter: parent.verticalCenter }
            spacing: 4
            Text {
                width: parent.width
                elide: Text.ElideRight
                text: Network.connected ? (Network.ssid !== "" ? Network.ssid : Network.type) : Translation.tr("Disconnected")
                color: Theme.widget.textColor
                font.family: Theme.glass.sans
                font.pixelSize: 15
                font.bold: true
            }
            Text {
                visible: Network.connected
                width: parent.width
                elide: Text.ElideRight
                text: (root._wifi ? Translation.tr("Wi-Fi") : Translation.tr("Ethernet"))
                    + (Network.ipAddress !== "" ? "  ·  " + Network.ipAddress : "")
                    + (Network.upSince > 0 ? "  ·  " + Translation.tr("up for %1").arg(root._for(Network.upSince)) : "")
                color: Theme.widget.textColorDim
                font.family: Theme.glass.mono
                font.pixelSize: Theme.widget.fontSizeSmall + 1
            }
        }

        // A Wi-Fi's signal: five bars, and its share.
        Row {
            id: bars
            visible: Network.connected && root._wifi
            anchors { right: parent.right; rightMargin: 16; verticalCenter: parent.verticalCenter }
            spacing: 10
            Row {
                anchors.verticalCenter: parent.verticalCenter
                spacing: 3
                Repeater {
                    model: 5
                    delegate: Rectangle {
                        required property int index
                        anchors.bottom: parent.bottom
                        width: 5
                        height: 6 + index * 3.5
                        radius: 2
                        color: Network.wifiSignal >= (index + 1) * 20 ? Theme.glass.cyan : Theme.colors.outline
                        Behavior on color { ColorAnimation { duration: Theme.animation.duration } }
                    }
                }
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: Network.wifiSignal + "%"
                color: Theme.widget.textColor
                font.family: Theme.glass.mono
                font.pixelSize: Theme.widget.fontSize
                font.bold: true
            }
        }
    }

    // ── What comes and goes ───────────────────────────────────────────────────
    Row {
        visible: Network.connected
        width: parent.width
        spacing: 12

        Traffic {
            width: (parent.width - parent.spacing) / 2
            glyph: "↓"
            label: Translation.tr("Download")
            rate: Network.rxBytesPerSec
            history: Network.rxHistory
            total: Network.rxBytes
            ink: Theme.glass.cyan
        }
        Traffic {
            width: (parent.width - parent.spacing) / 2
            glyph: "↑"
            label: Translation.tr("Upload")
            rate: Network.txBytesPerSec
            history: Network.txHistory
            total: Network.txBytes
            ink: Theme.colors.primary
        }
    }
}
