pragma ComponentBehavior: Bound

import QtQuick

import qs.themes
import qs.services
import qs.modules.audio
import qs.modules.common

// AdapterView — the adapter, as Blueman's adapter preferences show it: its name, which other devices see
// and which can be changed; its power; its visibility — hidden, always visible, or visible for a few
// minutes — and whether it may be paired with.
Column {
    id: root

    readonly property var a: BluetoothService.adapter
    readonly property bool _on: BluetoothService.powered
    // "hidden" | "always" | "temporary"
    readonly property string _visibility: !a || !a.discoverable ? "hidden"
        : (a.discoverable_timeout ?? 0) > 0 ? "temporary" : "always"
    // The minutes a temporary visibility lasts: the adapter's own where it holds one, else three.
    property int _minutes: a && (a.discoverable_timeout ?? 0) > 0 ? Math.max(1, Math.round(a.discoverable_timeout / 60)) : 3

    property bool _renaming: false

    spacing: 10

    // ── Name and power ────────────────────────────────────────────────────────
    Rectangle {
        width:  root.width
        height: 64
        radius: Theme.rounding.button
        color: Theme.widget.subtleBackground

        Text {
            id: glyph
            anchors { left: parent.left; leftMargin: 14; verticalCenter: parent.verticalCenter }
            text: root._on ? "󰂯" : "󰂲"
            color: root._on ? Theme.colors.primary : Theme.widget.textColorDim
            font.family:    Theme.widget.fontFamily
            font.pixelSize: Theme.widget.fontSizeLarge + 8
        }

        Column {
            anchors { left: glyph.right; leftMargin: 14; right: power.left; rightMargin: 10; verticalCenter: parent.verticalCenter }
            spacing: 2

            Row {
                width: parent.width
                spacing: 6
                visible: !root._renaming
                Text {
                    id: alias
                    width: Math.min(implicitWidth, parent.width - rename.width - parent.spacing)
                    text: root.a ? root.a.alias : Translation.tr("No adapter")
                    color: Theme.widget.textColor
                    font.family:    Theme.widget.fontFamily
                    font.pixelSize: Theme.widget.fontSizeLarge
                    font.bold: true
                    elide: Text.ElideRight
                }
                PillButton {
                    id: rename
                    anchors.verticalCenter: alias.verticalCenter
                    visible: root.a !== null
                    glyph: "󰏫"
                    implicitHeight: 22
                    onClicked: {
                        aliasInput.text = root.a.alias
                        root._renaming = true
                        aliasInput.forceActiveFocus()
                        aliasInput.selectAll()
                    }
                }
            }

            Row {
                width: parent.width
                spacing: 6
                visible: root._renaming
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
                        BluetoothService.setAdapter({ "alias": aliasInput.text.trim() })
                        root._renaming = false
                    }
                }
                // The name the system gave it, given back.
                PillButton {
                    id: reset
                    visible: BluetoothService.adapterName !== "" && root.a !== null && BluetoothService.adapterName !== root.a.alias
                    glyph: "󰑓"
                    onClicked: {
                        BluetoothService.setAdapter({ "alias": "" })
                        root._renaming = false
                    }
                }
                PillButton {
                    id: cancel
                    glyph: "󰅖"
                    onClicked: root._renaming = false
                }
            }

            Text {
                width: parent.width
                text: !root.a ? ""
                    : root.a.address + "  ·  " + root.a.id
                      + (root.a.discovering ? "  ·  " + Translation.tr("searching") : "")
                color: Theme.widget.textColorDim
                font.family:    Theme.widget.fontFamily
                font.pixelSize: Theme.widget.fontSizeSmall
                elide: Text.ElideRight
            }
        }

        PillButton {
            id: power
            anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter }
            visible: root.a !== null
            width: 96
            glyph: "󰐥"
            text: root._on ? "On" : "Off"
            on: root._on
            onClicked: BluetoothService.setPowered(!root._on)
        }
    }

    // ── Visibility ────────────────────────────────────────────────────────────
    Rectangle {
        visible: root.a !== null
        width:  root.width
        height: visibility.implicitHeight + 20
        radius: Theme.rounding.button
        color: Theme.widget.subtleBackground
        opacity: root._on ? 1 : 0.5

        Column {
            id: visibility
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 10 }
            spacing: 8

            Row {
                spacing: 8
                Text {
                    text: root._visibility === "hidden" ? "󰈉" : "󰈈"
                    color: root._visibility === "hidden" ? Theme.widget.textColorDim : Theme.colors.primary
                    font.family:    Theme.widget.fontFamily
                    font.pixelSize: Theme.widget.fontSize
                }
                Text {
                    text: Translation.tr("Visibility")
                    color: Theme.widget.textColor
                    font.family:    Theme.widget.fontFamily
                    font.pixelSize: Theme.widget.fontSize
                    font.bold: true
                }
            }
            Text {
                width: parent.width
                wrapMode: Text.WordWrap
                text: Translation.tr("Whether other devices find this one when they search.")
                color: Theme.widget.textColorDim
                font.family:    Theme.widget.fontFamily
                font.pixelSize: Theme.widget.fontSizeSmall
            }

            Flow {
                width: parent.width
                spacing: 6
                PillButton {
                    text: "Hidden"
                    on: root._visibility === "hidden"
                    enabled: root._on
                    onClicked: BluetoothService.setAdapter({ "discoverable": false })
                }
                PillButton {
                    text: "Always visible"
                    on: root._visibility === "always"
                    enabled: root._on
                    onClicked: BluetoothService.setAdapter({ "discoverable_timeout": 0, "discoverable": true })
                }
                PillButton {
                    text: "Temporarily visible"
                    on: root._visibility === "temporary"
                    enabled: root._on
                    onClicked: BluetoothService.setAdapter({ "discoverable_timeout": root._minutes * 60, "discoverable": true })
                }
            }

            ChoiceList {
                visible: root._visibility === "temporary"
                width: parent.width
                label: "For"
                options: [1, 3, 5, 10, 30].map(m => ({ "key": m, "text": m + " " + Translation.tr(m === 1 ? "minute" : "minutes") }))
                current: root._minutes
                onChosen: key => {
                    root._minutes = key
                    BluetoothService.setAdapter({ "discoverable_timeout": key * 60, "discoverable": true })
                }
            }
        }
    }

    // ── Pairable ──────────────────────────────────────────────────────────────
    Rectangle {
        visible: root.a !== null
        width:  root.width
        height: 52
        radius: Theme.rounding.button
        color: Theme.widget.subtleBackground
        opacity: root._on ? 1 : 0.5

        Text {
            id: lock
            anchors { left: parent.left; leftMargin: 10; verticalCenter: parent.verticalCenter }
            text: root.a && root.a.pairable ? "󰌿" : "󰌾"
            color: root.a && root.a.pairable ? Theme.colors.primary : Theme.widget.textColorDim
            font.family:    Theme.widget.fontFamily
            font.pixelSize: Theme.widget.fontSize
        }
        Column {
            anchors { left: lock.right; leftMargin: 8; right: pairable.left; rightMargin: 10; verticalCenter: parent.verticalCenter }
            spacing: 1
            Text {
                text: Translation.tr("Pairable")
                color: Theme.widget.textColor
                font.family:    Theme.widget.fontFamily
                font.pixelSize: Theme.widget.fontSize
                font.bold: true
            }
            Text {
                width: parent.width
                text: Translation.tr("Whether a device may ask to pair with this one.")
                color: Theme.widget.textColorDim
                font.family:    Theme.widget.fontFamily
                font.pixelSize: Theme.widget.fontSizeSmall
                elide: Text.ElideRight
            }
        }
        PillButton {
            id: pairable
            anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
            width: 96
            enabled: root._on
            text: root.a && root.a.pairable ? "On" : "Off"
            on: root.a !== null && root.a.pairable === true
            onClicked: BluetoothService.setAdapter({ "pairable": !root.a.pairable })
        }
    }
}
