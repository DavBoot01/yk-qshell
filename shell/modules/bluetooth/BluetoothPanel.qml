pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls.Basic as QC

import qs.themes
import qs.services
import qs.widgets

// BluetoothPanel — the adapter, a pairing or a file offered waiting for the person, the files moving and
// those that just moved, the paired devices and those in range.
//
// Everything comes from BluetoothService; while this tab is open the adapter discovers. The whole of it —
// a device's services, trust and block, its name, the adapter's visibility — is the manager's, a button
// away.
//
// As glass has it (Theme.glass): the devices as cards (BluetoothListItem), those in range under a heading.
Item {
    id: root

    // Its panel's page shown, the panel open (PageStack tells it): the service flows meanwhile.
    property bool shown: false
    Binding {
        target: BluetoothService
        property: "pageShown"
        value: true
        when: root.shown
        restoreMode: Binding.RestoreBindingOrValue
    }

    implicitWidth:  parent ? parent.width  : 0
    implicitHeight: parent ? parent.height : 0

    // The height the page needs, for the panel to fit it: the list whole.
    readonly property real preferredHeight: devices.y + deviceList.implicitHeight

    // In range: those with no name of their own are the manager's, as they are Blueman's on demand.
    readonly property var _inRange: BluetoothService.discovered.filter(d => !!d.name || !("name" in d))

    // ── Header: the adapter, its power, and the manager ───────────────────────
    Row {
        id: header
        anchors { top: parent.top; left: parent.left; right: parent.right }
        height: Theme.glass.enabled ? 38 : 32
        spacing: Theme.glass.enabled ? 8 : 6

        Text {
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width - (power.visible ? power.width + parent.spacing : 0) - more.width - parent.spacing
            text: !BluetoothService.available ? "󰂲  " + Translation.tr("No adapter")
                : BluetoothService.powered ? "󰂯  " + Translation.tr("Bluetooth on")
                : "󰂲  " + Translation.tr("Bluetooth off")
            color: BluetoothService.powered ? Theme.widget.textColor : Theme.widget.textColorDim
            font.family:    Theme.glass.enabled ? Theme.glass.sans : Theme.widget.fontFamily
            font.pixelSize: Theme.glass.enabled ? 15 : Theme.widget.fontSize
            font.bold:      Theme.glass.enabled
            elide: Text.ElideRight
        }

        PillButton {
            id: power
            anchors.verticalCenter: parent.verticalCenter
            visible: BluetoothService.available
            width: 70
            text: BluetoothService.powered ? "Turn off" : "Turn on"
            onClicked: BluetoothService.setPowered(!BluetoothService.powered)
        }

        Rectangle {
            id: more
            anchors.verticalCenter: parent.verticalCenter
            width: Theme.glass.enabled ? 36 : 30
            height: Theme.glass.enabled ? 36 : 30
            radius: Theme.glass.enabled ? 11 : Theme.rounding.button
            color: Theme.glass.enabled ? (moreHover.containsMouse ? Theme.widget.hoverBackground : Theme.widget.subtleBackground)
                 : moreHover.containsMouse ? Theme.widget.hoverBackground : "transparent"
            border.width: Theme.glass.enabled ? 1 : 0
            border.color: Theme.glass.wellBorder
            Text {
                anchors.centerIn: parent
                text: "󰒓"
                color: Theme.widget.textColorDim
                font.family:    Theme.widget.fontFamily
                font.pixelSize: Theme.widget.fontSize
            }
            MouseArea {
                id: moreHover
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: BluetoothManager.open(BluetoothManager.focusedScreen(),
                                                 BluetoothService.powered ? "devices" : "adapter")
            }
        }
    }

    // ── A pairing waiting for the person ──────────────────────────────────────
    PairingCard {
        id: pairingCard
        anchors { top: header.bottom; left: parent.left; right: parent.right }
        anchors.topMargin: visible ? 6 : 0
        height: implicitHeight
    }

    // ── A file offered, waiting for the person ────────────────────────────────
    OfferCard {
        id: offerCard
        anchors { top: pairingCard.bottom; left: parent.left; right: parent.right }
        anchors.topMargin: visible ? 6 : 0
        height: implicitHeight
    }

    // ── Error banner ──────────────────────────────────────────────────────────
    Rectangle {
        id: errorBanner
        anchors { top: offerCard.bottom; left: parent.left; right: parent.right }
        anchors.topMargin: 6
        visible: BluetoothService.lastError !== ""
        height: visible ? 30 : 0
        radius: Theme.rounding.button
        color: Qt.rgba(Theme.widget.colorCritical.r, Theme.widget.colorCritical.g, Theme.widget.colorCritical.b, 0.15)
        Text {
            anchors { left: parent.left; leftMargin: 10; verticalCenter: parent.verticalCenter }
            width: parent.width - 16
            text: "󰀨  " + BluetoothService.lastError
            color: Theme.widget.colorCritical
            font.family:    Theme.widget.fontFamily
            font.pixelSize: Theme.widget.fontSizeSmall
            elide: Text.ElideRight
        }
    }

    // ── The devices ───────────────────────────────────────────────────────────
    QC.ScrollView {
        id: devices
        anchors { top: errorBanner.bottom; left: parent.left; right: parent.right; bottom: parent.bottom }
        anchors.topMargin: 6
        clip: true
        QC.ScrollBar.vertical.policy: QC.ScrollBar.AsNeeded
        QC.ScrollBar.horizontal.policy: QC.ScrollBar.AlwaysOff

        Column {
            id: deviceList
            width: parent.width
            spacing: Theme.glass.enabled ? 8 : 2

            // The files moving, and the last three that moved: all of them are in the manager's Files.
            readonly property var _files: BluetoothService.transfers
                .filter((t, i) => !BluetoothService._ended(t) || i < 3)

            Item {
                visible: deviceList._files.length > 0
                width: parent.width
                height: filesLabel.implicitHeight + 6
                Text {
                    id: filesLabel
                    anchors { left: parent.left; bottom: parent.bottom; bottomMargin: 4 }
                    text: Translation.tr("Files")
                    color: Theme.widget.textColorDim
                    font.family:    Theme.widget.fontFamily
                    font.pixelSize: Theme.widget.fontSizeSmall
                }
                Text {
                    anchors { right: parent.right; bottom: parent.bottom; bottomMargin: 4 }
                    text: Translation.tr("All files") + " ›"
                    color: allHover.containsMouse ? Theme.widget.textColor : Theme.widget.textColorDim
                    font.family:    Theme.widget.fontFamily
                    font.pixelSize: Theme.widget.fontSizeSmall
                    MouseArea {
                        id: allHover
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: BluetoothManager.open(BluetoothManager.focusedScreen(), "files")
                    }
                }
            }

            Repeater {
                model: deviceList._files
                delegate: TransferItem {
                    required property var modelData
                    width:    parent ? parent.width : 0
                    transfer: modelData
                }
            }

            Item {
                visible: deviceList._files.length > 0
                width: parent.width
                height: 8
            }

            Repeater {
                model: BluetoothService.powered ? BluetoothService.devices : []
                delegate: BluetoothListItem {
                    required property var modelData
                    width:  parent ? parent.width : 0
                    device: modelData
                    busy:   BluetoothService.busy === modelData.address
                    onActivated: modelData.connected ? BluetoothService.disconnect(modelData.address)
                                                     : BluetoothService.connect(modelData.address)
                    onForgetRequested: BluetoothService.forget(modelData.address)
                }
            }

            Text {
                visible: BluetoothService.powered && root._inRange.length > 0
                width: parent.width
                text: Translation.tr("In range")
                color: Theme.widget.textColorDim
                font.family:    Theme.glass.enabled ? Theme.glass.sans : Theme.widget.fontFamily
                font.pixelSize: Theme.widget.fontSizeSmall
                // Glass: a heading in capitals.
                font.bold:      Theme.glass.enabled
                font.capitalization: Theme.glass.enabled ? Font.AllUppercase : Font.MixedCase
                font.letterSpacing:  Theme.glass.enabled ? 0.9 : 0
                leftPadding: Theme.glass.enabled ? 4 : 0
                topPadding: Theme.glass.enabled ? 6 : 10
                bottomPadding: Theme.glass.enabled ? 0 : 4
            }

            Repeater {
                model: BluetoothService.powered ? root._inRange : []
                delegate: BluetoothListItem {
                    required property var modelData
                    width:  parent ? parent.width : 0
                    device: modelData
                    busy:   BluetoothService.busy === modelData.address
                    onActivated:       BluetoothService.pair(modelData.address)
                    onCancelRequested: BluetoothService.cancelPairing(modelData.address)
                }
            }

            Text {
                visible: BluetoothService.powered && BluetoothService.devices.length === 0
                         && root._inRange.length === 0
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                text: Translation.tr("Looking for devices…")
                color: Theme.widget.textColorDim
                font.family:    Theme.widget.fontFamily
                font.pixelSize: Theme.widget.fontSize
                topPadding: 20
            }
        }
    }
}
