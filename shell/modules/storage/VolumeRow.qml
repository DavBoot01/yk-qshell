pragma ComponentBehavior: Bound

import QtQuick

import qs.themes
import qs.services
import qs.modules.common
import qs.modules.bluetooth
import qs.modules.network

// VolumeRow — one volume of a drive: its name, filesystem and size, where it is mounted and how full it is,
// and what can be done with it — open it, mount or unmount it, unlock an encrypted one with its passphrase
// or lock it again, format one on a removable drive. A volume the system runs on is marked, and never
// changed here: the Plugin refuses it anyway.
Rectangle {
    id: root

    required property var volume
    property bool removable: false

    // An unlocked container is dealt with through its cleartext device.
    readonly property var _inner: root.volume && root.volume.cleartext ? StorageService.device(root.volume.cleartext) : null
    readonly property var _fsDevice: root._inner ?? root.volume
    readonly property bool _crypto: root.volume.usage === "crypto"
    readonly property bool _locked: root._crypto && !root.volume.cleartext
    readonly property bool _mountable: root._fsDevice.usage === "filesystem"
    readonly property bool _mounted: root._fsDevice.mountpoints.length > 0
    readonly property bool _system: root.volume.hint_system
    readonly property var _space: StorageService.fs(root._fsDevice.path)
    readonly property bool _busy: StorageService.busy === root.volume.path || StorageService.busy === root._fsDevice.path

    property bool _asking: false
    property bool _formatting: false

    implicitHeight: column.implicitHeight + 16
    radius: Theme.rounding.button
    color: hover.containsMouse ? Theme.widget.hoverBackground : "transparent"

    HoverHandler { id: hover }

    Column {
        id: column
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 8 }
        spacing: 6

        Item {
            width: parent.width
            height: Math.max(info.implicitHeight, actions.implicitHeight)

            Text {
                id: glyph
                anchors { left: parent.left; verticalCenter: parent.verticalCenter }
                text: root._locked ? "󰌾" : root._crypto ? "󰌿" : root.volume.fstype === "swap" ? "󰾴" : root._mounted ? "󰉋" : "󰉖"
                color: root._mounted ? Theme.colors.primary : Theme.widget.textColorDim
                font.family: Theme.widget.fontFamily
                font.pixelSize: Theme.widget.fontSize
            }

            Column {
                id: info
                anchors { left: glyph.right; leftMargin: 10; right: actions.left; rightMargin: 10; verticalCenter: parent.verticalCenter }
                spacing: 2
                Row {
                    spacing: 8
                    width: parent.width
                    Text {
                        text: StorageMenu.name(root._fsDevice.label ? root._fsDevice : root.volume)
                        color: Theme.widget.textColor
                        font.family: Theme.widget.fontFamily
                        font.pixelSize: Theme.widget.fontSize
                        font.bold: true
                        elide: Text.ElideRight
                        width: Math.min(implicitWidth, parent.width - tag.width - 8)
                    }
                    Text {
                        id: tag
                        visible: root._system
                        anchors.verticalCenter: parent.verticalCenter
                        text: Translation.tr("system")
                        color: Theme.widget.colorWarn
                        font.family: Theme.widget.fontFamily
                        font.pixelSize: Theme.widget.fontSizeSmall - 1
                    }
                }
                Text {
                    width: parent.width
                    text: [root.volume.path,
                           root._crypto ? (root._locked ? Translation.tr("encrypted, locked") : Translation.tr("encrypted") + " · " + (root._fsDevice.fstype ?? "")) : (root.volume.fstype ?? Translation.tr("no filesystem")),
                           Format.bytes(root.volume.size),
                           root._mounted ? root._fsDevice.mountpoints.join(", ") : ""].filter(s => s).join("  ·  ")
                    color: Theme.widget.textColorDim
                    font.family: Theme.widget.fontFamily
                    font.pixelSize: Theme.widget.fontSizeSmall
                    elide: Text.ElideMiddle
                }
            }

            Row {
                id: actions
                anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                spacing: 4
                visible: !root._busy

                PillButton {
                    visible: root._mountable && (root._mounted || !root._system)
                    glyph: "󰏌"
                    text: "Open"
                    onClicked: StorageService.open(root._fsDevice.path)
                }
                PillButton {
                    visible: root._mountable && !root._system
                    glyph: root._mounted ? "󰕔" : "󰁝"
                    text: root._mounted ? "Unmount" : "Mount"
                    onClicked: root._mounted ? StorageService.unmount(root._fsDevice.path) : StorageService.mount(root._fsDevice.path)
                }
                PillButton {
                    visible: root._locked && !root._system
                    glyph: "󰌿"
                    text: "Unlock"
                    on: root._asking
                    onClicked: {
                        root._asking = !root._asking
                        if (root._asking)
                            passphrase.input.forceActiveFocus()
                    }
                }
                PillButton {
                    visible: root._crypto && !root._locked && !root._mounted && !root._system
                    glyph: "󰌾"
                    text: "Lock"
                    onClicked: StorageService.lock(root.volume.path)
                }
                PillButton {
                    visible: root.removable && !root._system && !root._mounted && !root._crypto
                    glyph: "󰃢"
                    on: root._formatting
                    onClicked: root._formatting = !root._formatting
                }
            }

            Text {
                anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                visible: root._busy
                text: "󰔟  " + Translation.tr("working…")
                color: Theme.widget.textColorDim
                font.family: Theme.widget.fontFamily
                font.pixelSize: Theme.widget.fontSizeSmall
            }
        }

        // How full it is, where it is mounted.
        Row {
            visible: root._space !== null
            width: parent.width
            spacing: 10
            Meter {
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width - used.width - parent.spacing
                value: root._space ? root._space.used / Math.max(1, root._space.total) : 0
            }
            Text {
                id: used
                text: root._space ? Format.bytes(root._space.free) + " " + Translation.tr("free of") + " " + Format.bytes(root._space.total) : ""
                color: Theme.widget.textColorDim
                font.family: Theme.widget.fontFamily
                font.pixelSize: Theme.widget.fontSizeSmall
            }
        }

        // The passphrase of an encrypted volume: handed to the command and kept nowhere.
        Row {
            visible: root._asking && root._locked
            width: parent.width
            spacing: 6
            Field {
                id: passphrase
                width: parent.width - unlock.width - parent.spacing
                secret: true
                hint: Translation.tr("Passphrase")
                onAccepted: unlock.clicked()
            }
            PillButton {
                id: unlock
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 2
                text: "Unlock"
                on: true
                enabled: passphrase.text !== ""
                onClicked: {
                    StorageService.unlock(root.volume.path, passphrase.text)
                    passphrase.text = ""
                    root._asking = false
                }
            }
        }

        FormatCard {
            visible: root._formatting
            width: parent.width
            volume: root.volume
            onDone: root._formatting = false
        }
    }
}
