pragma ComponentBehavior: Bound

import QtQuick

import qs.themes
import qs.services
import qs.widgets

// BluetoothListItem — one device, on a line: what it is, its name, its state — trusted, blocked, connected,
// its battery — the strength of its signal while a discovery hears it, and the action that fits it:
// connect or disconnect a paired device, pair one in range, or give up a pairing under way.
//
// Props: device (as BluetoothService gives it), busy (a command runs on it)
// Emits: activated() on the action, forgetRequested() on the secondary action of a paired device,
//        cancelRequested() on the action of a device pairing
//
// As glass has it (Theme.glass): a card of its own, sunk into the glass (Well) or, connected, tinted with the
// accent; its glyph in a tinted box; the action that joins (Connect, Pair) lit.
Item {
    id: root

    required property var device
    property bool busy: false

    signal activated()
    signal forgetRequested()
    signal cancelRequested()

    readonly property bool _paired:    root.device.paired === true
    readonly property bool _connected: root.device.connected === true
    readonly property bool _blocked:   root.device.blocked === true
    readonly property int  _battery:   root.device.battery ?? -1
    // A device that states no name of its own goes by its address, as BlueZ makes its alias.
    readonly property bool _unnamed:   !root.device.name && (root.device.alias ?? "").replace(/-/g, ":") === root.device.address

    readonly property bool _glass: Theme.glass.enabled
    readonly property color _accent: Theme.colors.primary

    implicitHeight: root._glass ? 58 : 44
    implicitWidth:  parent ? parent.width : 0

    Well {
        anchors.fill: parent
        visible: root._glass && !root._connected
        radius: 14
    }

    Rectangle {
        anchors.fill: parent
        radius: root._glass ? 14 : Theme.rounding.button
        color: root._connected
            ? Qt.rgba(root._accent.r, root._accent.g, root._accent.b, root._glass ? 0.10 : 0.12)
            : rowHover.containsMouse ? Theme.widget.hoverBackground : "transparent"
        border.width: root._glass && root._connected ? 1 : 0
        border.color: Qt.rgba(root._accent.r, root._accent.g, root._accent.b, 0.30)

        Behavior on color { ColorAnimation { duration: Theme.animation.duration } }
    }

    Rectangle {
        id: glyph
        anchors { left: parent.left; leftMargin: root._glass ? 10 : 8; verticalCenter: parent.verticalCenter }
        width: root._glass ? 38 : 18
        height: root._glass ? 38 : 18
        radius: 11
        readonly property color ink: root._blocked ? Theme.widget.colorCritical
            : root._connected ? root._accent : root._glass ? Theme.glass.cyan : Theme.widget.textColorDim
        color: root._glass ? Qt.rgba(ink.r, ink.g, ink.b, root._connected ? 0.20 : 0.12) : "transparent"
        Text {
            anchors.centerIn: parent
            text: BluetoothGlyphs.device(root.device)
            color: glyph.ink
            font.family:    Theme.widget.fontFamily
            font.pixelSize: Theme.widget.fontSize + (root._glass ? 4 : 0)
        }
    }

    Column {
        anchors { left: glyph.right; leftMargin: root._glass ? 12 : 10; right: actions.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
        spacing: root._glass ? 3 : 1

        Row {
            width: parent.width
            spacing: 6
            Text {
                id: name
                width: Math.min(implicitWidth, parent.width - emblems.width - parent.spacing)
                text: root.device.alias || root.device.address
                color: root._unnamed ? Theme.widget.textColorDim : Theme.widget.textColor
                font.family:    root._glass ? Theme.glass.sans : Theme.widget.fontFamily
                font.pixelSize: Theme.widget.fontSize
                font.weight:    root._glass ? Font.DemiBold : Font.Normal
                elide: Text.ElideRight
            }
            // Blueman's emblems: trusted, blocked.
            Row {
                id: emblems
                anchors.verticalCenter: name.verticalCenter
                spacing: 4
                Text {
                    visible: root._paired && root.device.trusted === true
                    text: "󰓎"
                    color: Theme.widget.colorWarn
                    font.family:    Theme.widget.fontFamily
                    font.pixelSize: Theme.widget.fontSizeSmall
                }
                Text {
                    visible: root._blocked
                    text: "󰜺"
                    color: Theme.widget.colorCritical
                    font.family:    Theme.widget.fontFamily
                    font.pixelSize: Theme.widget.fontSizeSmall
                }
            }
        }
        Text {
            width: parent.width
            visible: text !== ""
            text: {
                if (root.busy)
                    return root._paired ? Translation.tr("Working…") : Translation.tr("Pairing…")
                const parts = []
                const kind = BluetoothGlyphs.kindName(root.device)
                if (kind !== "")
                    parts.push(kind)
                if (root._blocked)
                    parts.push(Translation.tr("Blocked"))
                else if (root._connected)
                    parts.push(Translation.tr("Connected"))
                if (root._connected && root._battery >= 0)
                    parts.push(root._battery + "%")
                return parts.join(" · ")
            }
            color: root._glass && root._connected ? Qt.lighter(root._accent, 1.25) : Theme.widget.textColorDim
            font.family:    root._glass ? Theme.glass.mono : Theme.widget.fontFamily
            font.pixelSize: Theme.widget.fontSizeSmall
            elide: Text.ElideRight
        }
    }

    Row {
        id: actions
        anchors { right: parent.right; rightMargin: root._glass ? 10 : 6; verticalCenter: parent.verticalCenter }
        spacing: 6

        SignalBars {
            anchors.verticalCenter: parent.verticalCenter
            bars: BluetoothGlyphs.bars(root.device.rssi)
        }

        PillButton {
            anchors.verticalCenter: parent.verticalCenter
            visible: root._paired && !root._connected && !root.busy && rowHover.containsMouse
            glyph: "󰆴"
            onClicked: root.forgetRequested()
        }

        PillButton {
            anchors.verticalCenter: parent.verticalCenter
            width: 86
            visible: !root._blocked
            // A pairing under way is given up from here: it waits for the person otherwise.
            enabled: !root.busy || !root._paired
            text: !root._paired ? (root.busy ? "Cancel" : "Pair")
                : root._connected ? "Disconnect" : "Connect"
            // Glass: what joins, lit.
            on: root._glass && !root.busy && !root._connected
            onClicked: !root._paired && root.busy ? root.cancelRequested() : root.activated()
        }
    }

    MouseArea {
        id: rowHover
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.NoButton
    }
}
