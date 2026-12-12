pragma ComponentBehavior: Bound

import QtQuick

import qs.themes
import qs.services
import qs.widgets

// NetworkWells — the network page as glass has it (Theme.glass), cards sunk into the panel (Well):
//   Connection   its glyph in a tinted box, its name, its kind and address; a Wi-Fi's signal as bars
//   Download     what comes, now and over the last minute, cyan
//   Upload       what goes, the same, in the accent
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

        height: 116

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
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 14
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
            ink: Theme.glass.cyan
        }
        Traffic {
            width: (parent.width - parent.spacing) / 2
            glyph: "↑"
            label: Translation.tr("Upload")
            rate: Network.txBytesPerSec
            history: Network.txHistory
            ink: Theme.colors.primary
        }
    }
}
