pragma ComponentBehavior: Bound

import QtQuick

import qs.themes
import qs.services
import qs.modules.audio
import qs.modules.common

// DeviceCard — one paired device in the Bluetooth manager, as Blueman's device menu and its properties
// show it. On a line: what it is, its name, its emblems, its battery and its connection. Opened by a click:
//
//   Actions   connect or disconnect; trust (it connects with no question asked) or not; block (it may not
//             connect at all) or unblock; rename it, or give back its own name; send it files, chosen in
//             the manager's file picker; its audio profile, in the mixer, for a device of sound; remove
//             it, at a second click
//   Services  each service it offers that connects alone — an audio sink, a headset, an input, a network —
//             with its connect and disconnect
//   Details   its address and its type, its own name, its vendor and product, how it paired, the power it
//             advertises and the strength it is heard with
//
// Props: device (as BluetoothService gives it), expanded
// Emits: toggled() at a click on its line, for whoever holds `expanded` to open or close it
Item {
    id: root

    required property var device
    property bool expanded: false

    signal toggled()

    readonly property string _address:   root.device.address
    readonly property bool   _connected: root.device.connected === true
    readonly property bool   _trusted:   root.device.trusted === true
    readonly property bool   _blocked:   root.device.blocked === true
    readonly property bool   _busy:      BluetoothService.busy === root._address
    readonly property int    _battery:   root.device.battery ?? -1
    readonly property var    _services:  root.device.services ?? []
    readonly property var    _connectable: _services.filter(s => BluetoothGlyphs.connectable.includes(s.name))
        .sort((a, b) => BluetoothGlyphs.connectable.indexOf(a.name) - BluetoothGlyphs.connectable.indexOf(b.name))

    property bool _renaming: false
    property bool _confirmRemove: false

    onExpandedChanged: if (!root.expanded) { root._renaming = false; root._confirmRemove = false }

    implicitWidth:  parent ? parent.width : 0
    implicitHeight: column.implicitHeight + 16

    Rectangle {
        anchors.fill: parent
        radius: Theme.rounding.button
        color: root._connected
            ? Qt.rgba(Theme.colors.primary.r, Theme.colors.primary.g, Theme.colors.primary.b, 0.12)
            : headHover.containsMouse && !root.expanded ? Theme.widget.hoverBackground : Theme.widget.subtleBackground

        Behavior on color { ColorAnimation { duration: Theme.animation.duration } }
    }

    Column {
        id: column
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 8 }
        spacing: 10

        // ── The line ──────────────────────────────────────────────────────────
        Item {
            width:  parent.width
            height: 34

            MouseArea {
                id: headHover
                anchors { left: parent.left; right: connect.left; top: parent.top; bottom: parent.bottom }
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.toggled()
            }

            Text {
                id: glyph
                anchors { left: parent.left; verticalCenter: parent.verticalCenter }
                width: 24
                horizontalAlignment: Text.AlignHCenter
                text: BluetoothGlyphs.device(root.device)
                color: root._blocked ? Theme.widget.colorCritical
                     : root._connected ? Theme.colors.primary : Theme.widget.textColorDim
                font.family:    Theme.widget.fontFamily
                font.pixelSize: Theme.widget.fontSizeLarge + 2
            }

            Column {
                anchors { left: glyph.right; leftMargin: 10; right: connect.left; rightMargin: 10; verticalCenter: parent.verticalCenter }
                spacing: 1

                Row {
                    width: parent.width
                    spacing: 6
                    Text {
                        id: title
                        width: Math.min(implicitWidth, parent.width - emblems.width - chevron.width - 2 * parent.spacing)
                        text: root.device.alias || root._address
                        color: Theme.widget.textColor
                        font.family:    Theme.widget.fontFamily
                        font.pixelSize: Theme.widget.fontSize
                        font.bold: root._connected
                        elide: Text.ElideRight
                    }
                    Row {
                        id: emblems
                        anchors.verticalCenter: title.verticalCenter
                        spacing: 4
                        Text {
                            visible: root._trusted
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
                    Text {
                        id: chevron
                        anchors.verticalCenter: title.verticalCenter
                        text: root.expanded ? "󰅃" : "󰅀"
                        color: Theme.widget.textColorDim
                        font.family:    Theme.widget.fontFamily
                        font.pixelSize: Theme.widget.fontSizeSmall
                    }
                }
                Text {
                    width: parent.width
                    text: {
                        if (root._busy)
                            return Translation.tr("Working…")
                        const parts = []
                        const kind = BluetoothGlyphs.kindName(root.device)
                        if (kind !== "")
                            parts.push(kind)
                        parts.push(root._blocked ? Translation.tr("Blocked")
                                 : root._connected ? Translation.tr("Connected") : Translation.tr("Not connected"))
                        return parts.join(" · ")
                    }
                    color: Theme.widget.textColorDim
                    font.family:    Theme.widget.fontFamily
                    font.pixelSize: Theme.widget.fontSizeSmall
                    elide: Text.ElideRight
                }
            }

            Row {
                id: connect
                anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                spacing: 8

                Row {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: root._battery >= 0
                    spacing: 3
                    Text {
                        text: BluetoothGlyphs.battery(root._battery)
                        color: root._battery <= 15 ? Theme.widget.colorCritical : Theme.widget.textColorDim
                        font.family:    Theme.widget.fontFamily
                        font.pixelSize: Theme.widget.fontSize
                    }
                    Text {
                        text: root._battery + "%"
                        color: Theme.widget.textColorDim
                        font.family:    Theme.widget.fontFamily
                        font.pixelSize: Theme.widget.fontSizeSmall
                        anchors.verticalCenter: parent.verticalCenter
                    }
                }

                SignalBars {
                    anchors.verticalCenter: parent.verticalCenter
                    bars: BluetoothGlyphs.bars(root.device.rssi)
                }

                PillButton {
                    anchors.verticalCenter: parent.verticalCenter
                    width: 96
                    enabled: !root._busy && !root._blocked
                    glyph: root._connected ? "󰌸" : "󰌷"
                    text:  root._connected ? "Disconnect" : "Connect"
                    onClicked: root._connected ? BluetoothService.disconnect(root._address)
                                               : BluetoothService.connect(root._address)
                }
            }
        }

        // ── Actions ───────────────────────────────────────────────────────────
        Flow {
            visible: root.expanded && !root._renaming
            width: parent.width
            spacing: 6

            PillButton {
                glyph: "󰓎"
                text: root._trusted ? "Trusted" : "Trust"
                on: root._trusted
                onClicked: BluetoothService.setTrusted(root._address, !root._trusted)
            }
            PillButton {
                glyph: "󰜺"
                text: root._blocked ? "Unblock" : "Block"
                on: root._blocked
                onClicked: BluetoothService.setBlocked(root._address, !root._blocked)
            }
            PillButton {
                glyph: "󰏫"
                text: "Rename"
                onClicked: {
                    aliasInput.text = root.device.alias ?? ""
                    root._renaming = true
                    aliasInput.forceActiveFocus()
                    aliasInput.selectAll()
                }
            }
            // Where the device says which services it offers, only to one that takes a file pushed.
            PillButton {
                visible: BluetoothService.files
                    && (root._services.length === 0 || root._services.some(s => s.name === "obex-push"))
                glyph: "󰈔"
                text: "Send files"
                onClicked: BluetoothManager.chooseFor(root._address, null)
            }
            PillButton {
                visible: BluetoothGlyphs.isAudio(root.device)
                glyph: "󰒓"
                text: "Audio profile"
                onClicked: Mixer.open(Mixer.focusedScreen(), "cards")
            }
            PillButton {
                glyph: "󰆴"
                text: root._confirmRemove ? "Remove it?" : "Remove"
                danger: true
                on: root._confirmRemove
                onClicked: {
                    if (root._confirmRemove)
                        BluetoothService.forget(root._address)
                    root._confirmRemove = !root._confirmRemove
                }
            }
        }

        // ── Rename ────────────────────────────────────────────────────────────
        Row {
            visible: root.expanded && root._renaming
            width: parent.width
            spacing: 6

            Rectangle {
                width: parent.width - save.width - reset.width - cancel.width - 3 * parent.spacing
                height: 26
                radius: Theme.rounding.button
                color: Theme.widget.activeBackground
                TextInput {
                    id: aliasInput
                    anchors { fill: parent; leftMargin: 8; rightMargin: 8 }
                    verticalAlignment: TextInput.AlignVCenter
                    color: Theme.widget.textColor
                    selectionColor: Theme.colors.primary
                    font.family:    Theme.widget.fontFamily
                    font.pixelSize: Theme.widget.fontSize
                    maximumLength: 64
                    clip: true
                    onAccepted: save.clicked()
                    Keys.onEscapePressed: event => { root._renaming = false; event.accepted = true }
                }
            }
            PillButton {
                id: save
                text: "Save"
                on: true
                enabled: aliasInput.text.trim() !== ""
                onClicked: {
                    BluetoothService.rename(root._address, aliasInput.text.trim())
                    root._renaming = false
                }
            }
            // The name the device states, given back.
            PillButton {
                id: reset
                visible: !!root.device.name && root.device.name !== root.device.alias
                glyph: "󰑓"
                onClicked: {
                    BluetoothService.rename(root._address, "")
                    root._renaming = false
                }
            }
            PillButton {
                id: cancel
                glyph: "󰅖"
                onClicked: root._renaming = false
            }
        }

        // ── Services ──────────────────────────────────────────────────────────
        Column {
            visible: root.expanded && root._connectable.length > 0
            width: parent.width
            spacing: 2

            Text {
                text: Translation.tr("Services")
                color: Theme.widget.textColorDim
                font.family:    Theme.widget.fontFamily
                font.pixelSize: Theme.widget.fontSizeSmall
                bottomPadding: 2
            }

            Repeater {
                model: root.expanded ? root._connectable : []
                delegate: Item {
                    id: service
                    required property var modelData
                    width:  parent.width
                    height: 30

                    Rectangle {
                        anchors.fill: parent
                        radius: Theme.rounding.button
                        color: serviceHover.containsMouse ? Theme.widget.hoverBackground : "transparent"
                    }
                    MouseArea {
                        id: serviceHover
                        anchors.fill: parent
                        hoverEnabled: true
                        acceptedButtons: Qt.NoButton
                    }
                    Text {
                        id: serviceGlyph
                        anchors { left: parent.left; leftMargin: 6; verticalCenter: parent.verticalCenter }
                        width: 18
                        horizontalAlignment: Text.AlignHCenter
                        text: BluetoothGlyphs.serviceGlyph(service.modelData.name)
                        color: Theme.widget.textColorDim
                        font.family:    Theme.widget.fontFamily
                        font.pixelSize: Theme.widget.fontSize
                    }
                    Text {
                        anchors { left: serviceGlyph.right; leftMargin: 8; right: serviceActions.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
                        text: BluetoothGlyphs.serviceName(service.modelData)
                        color: Theme.widget.textColor
                        font.family:    Theme.widget.fontFamily
                        font.pixelSize: Theme.widget.fontSizeSmall
                        elide: Text.ElideRight
                    }
                    Row {
                        id: serviceActions
                        anchors { right: parent.right; rightMargin: 2; verticalCenter: parent.verticalCenter }
                        spacing: 4
                        PillButton {
                            glyph: "󰌷"
                            enabled: !root._busy && !root._blocked
                            onClicked: BluetoothService.connectService(root._address, service.modelData.name)
                        }
                        PillButton {
                            glyph: "󰌸"
                            enabled: !root._busy && root._connected
                            onClicked: BluetoothService.disconnectService(root._address, service.modelData.name)
                        }
                    }
                }
            }
        }

        // ── Details ───────────────────────────────────────────────────────────
        Grid {
            id: details
            visible: root.expanded
            width: parent.width
            columns: 2
            columnSpacing: 14
            rowSpacing: 3

            readonly property var _rows: {
                const d = root.device
                const rows = [
                    ["Address", d.address + (d.address_type ? "  ·  " + Translation.tr(d.address_type === "random" ? "random" : "public") : "")]
                ]
                if (d.name && d.name !== d.alias)
                    rows.push(["Its name", d.name])
                const product = BluetoothGlyphs.product(d.modalias)
                if (product !== "")
                    rows.push(["Vendor:product", product])
                if (d.class)
                    rows.push(["Class", "0x" + d.class.toString(16).padStart(6, "0")])
                rows.push(["Paired", d.legacy_pairing ? Translation.tr("with a PIN (legacy)") : Translation.tr("yes")])
                if (d.rssi !== null && d.rssi !== undefined)
                    rows.push(["Signal", d.rssi + " dBm"])
                if (d.tx_power !== null && d.tx_power !== undefined)
                    rows.push(["Transmit power", d.tx_power + " dBm"])
                const others = (d.services ?? []).filter(s => !BluetoothGlyphs.connectable.includes(s.name))
                if (others.length > 0)
                    rows.push(["Also offers", others.map(s => BluetoothGlyphs.serviceName(s)).join(", ")])
                return rows
            }

            Repeater {
                model: root.expanded ? details._rows.length * 2 : 0
                delegate: Text {
                    required property int index
                    readonly property var row: details._rows[Math.floor(index / 2)]
                    readonly property bool label: index % 2 === 0
                    width: label ? 110 : column.width - 110 - 14
                    text: label ? Translation.tr(row[0]) : row[1]
                    color: label ? Theme.widget.textColorDim : Theme.widget.textColor
                    font.family:    Theme.widget.fontFamily
                    font.pixelSize: Theme.widget.fontSizeSmall
                    wrapMode: label ? Text.NoWrap : Text.WrapAnywhere
                    elide: label ? Text.ElideRight : Text.ElideNone
                }
            }
        }
    }
}
