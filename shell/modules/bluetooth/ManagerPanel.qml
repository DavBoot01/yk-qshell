pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls.Basic as QC

import qs.themes
import qs.services
import qs.modules.files
import qs.modules.common

// ManagerPanel — the whole of Bluetooth, in the middle of the screen (BluetoothManager, contentId
// "bluetooth"), as Blueman's manager has it, in three views:
//
//   Devices   every paired device: connected first, each opened to its actions, its services and its
//             details
//   Nearby    the devices in range that are not paired, the strongest first, with their signal: a click
//             pairs one; those with no name of their own are shown on demand
//   Files     the files sent and received, the newest first: how far each one is, its cancel while it
//             moves, the folder of a file received; files are sent from a device's card in Devices
//   Adapter   the adapter's name, its power, its visibility and whether it may be paired with
//
// A pairing waiting for the person, and the files a device offers, show above every view. Files to send to
// a device are chosen here too, in the shell's file picker (Send files on the device's card), which takes
// the place of the view until they are sent or the choice is given up; once sent, Files shows them going. Everything comes from BluetoothService, from
// the Plugin bluetooth; while the manager is open the devices flow and the adapter searches. Tab and
// Shift+Tab, or 1 to 4, turn the view; Esc closes.
FocusScope {
    id: root
    focus: true

    readonly property real preferredWidth: 620
    readonly property bool _picking: BluetoothManager.sendTo !== ""
    readonly property real preferredHeight: root._picking ? 640
        : Math.max(380, Math.min(700, scroll.y + list.implicitHeight + 4))

    readonly property var _nearby: BluetoothService.discovered
        .filter(d => BluetoothManager.showUnnamed || !!d.name || !("name" in d))
    readonly property int _unnamed: BluetoothService.discovered.length - root._nearby.length

    readonly property var _views: [
        { "id": "devices", "icon": "󰂱", "label": "Devices", "count": BluetoothService.devices.length },
        { "id": "nearby",  "icon": "󰍉", "label": "Nearby",  "count": root._nearby.length },
        { "id": "files",   "icon": "󰈔", "label": "Files",   "count": BluetoothService.moving },
        { "id": "adapter", "icon": "󰒓", "label": "Adapter", "count": 0 }
    ]

    readonly property string view: BluetoothManager.view

    // The device opened in Devices: one at a time.
    property string _open: ""

    function _turn(by: int): void {
        const i = root._views.findIndex(v => v.id === root.view)
        BluetoothManager.view = root._views[(i + by + root._views.length) % root._views.length].id
    }

    Keys.onPressed: event => {
        if (event.key === Qt.Key_Tab) { root._turn(1); event.accepted = true }
        else if (event.key === Qt.Key_Backtab) { root._turn(-1); event.accepted = true }
        else if (event.key >= Qt.Key_1 && event.key <= Qt.Key_4) {
            BluetoothManager.view = root._views[event.key - Qt.Key_1].id
            event.accepted = true
        }
    }

    // ── Header: the views ─────────────────────────────────────────────────────
    Row {
        id: header
        anchors { top: parent.top; horizontalCenter: parent.horizontalCenter }
        height: 34
        spacing: 4

        Repeater {
            model: root._views
            delegate: Rectangle {
                id: tab
                required property var modelData
                readonly property bool _active: root.view === modelData.id

                height: header.height
                width:  tabRow.implicitWidth + 22
                radius: height / 2
                color: _active ? Theme.widget.activeBackground
                     : tabHover.containsMouse ? Theme.widget.hoverBackground : "transparent"

                Behavior on color { ColorAnimation { duration: Theme.animation.duration } }

                Row {
                    id: tabRow
                    anchors.centerIn: parent
                    spacing: 6
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: tab.modelData.icon
                        color: tab._active ? Theme.colors.primary : Theme.widget.textColorDim
                        font.family:    Theme.widget.fontFamily
                        font.pixelSize: Theme.widget.fontSize
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: Translation.tr(tab.modelData.label)
                        color: tab._active ? Theme.widget.textColor : Theme.widget.textColorDim
                        font.family:    Theme.widget.fontFamily
                        font.pixelSize: Theme.widget.fontSizeSmall
                        font.bold: tab._active
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: tab.modelData.count > 0
                        text: tab.modelData.count
                        color: Theme.colors.primary
                        font.family:    Theme.widget.fontFamily
                        font.pixelSize: Theme.widget.fontSizeSmall
                        font.bold: true
                    }
                }

                MouseArea {
                    id: tabHover
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: BluetoothManager.view = tab.modelData.id
                }
            }
        }
    }

    // ── A pairing waiting for the person ──────────────────────────────────────
    PairingCard {
        id: pairing
        anchors { top: header.bottom; left: parent.left; right: parent.right }
        anchors.topMargin: visible ? 10 : 0
        height: implicitHeight
    }

    // ── Files a device offers ─────────────────────────────────────────────────
    OfferCard {
        id: offers
        anchors { top: pairing.bottom; left: parent.left; right: parent.right }
        anchors.topMargin: visible ? 10 : 0
        height: implicitHeight
    }

    // ── Error banner ──────────────────────────────────────────────────────────
    Rectangle {
        id: errorBanner
        anchors { top: offers.bottom; left: parent.left; right: parent.right }
        anchors.topMargin: visible ? 10 : 0
        readonly property string message: BluetoothService.error !== "" ? BluetoothService.error : BluetoothService.lastError
        visible: message !== ""
        height: visible ? 30 : 0
        radius: Theme.rounding.button
        color: Qt.rgba(Theme.widget.colorCritical.r, Theme.widget.colorCritical.g, Theme.widget.colorCritical.b, 0.15)
        Text {
            anchors { left: parent.left; leftMargin: 10; verticalCenter: parent.verticalCenter }
            width: parent.width - 16
            text: "󰀨  " + errorBanner.message
            color: Theme.widget.colorCritical
            font.family:    Theme.widget.fontFamily
            font.pixelSize: Theme.widget.fontSizeSmall
            elide: Text.ElideRight
        }
    }

    // ── The view ──────────────────────────────────────────────────────────────
    // ── Files to send: the picker, in place of the view ───────────────────────
    Loader {
        anchors { top: errorBanner.bottom; topMargin: 12; left: parent.left; right: parent.right; bottom: parent.bottom }
        active: root._picking
        sourceComponent: FilePicker {
            readonly property var _device: BluetoothService.device(BluetoothManager.sendTo)
            title: Translation.tr("Send files to") + " " + (_device ? (_device.alias || _device.address) : BluetoothManager.sendTo)
            acceptLabel: "Send"
            focus: true
            onAccepted: paths => {
                BluetoothService.sendFiles(BluetoothManager.sendTo, paths)
                BluetoothManager.sendTo = ""
                BluetoothManager.view = "files"
            }
            onRejected: BluetoothManager.sendTo = ""
        }
    }

    QC.ScrollView {
        id: scroll
        visible: !root._picking
        anchors { top: errorBanner.bottom; left: parent.left; right: parent.right; bottom: parent.bottom }
        anchors.topMargin: 12
        clip: true
        QC.ScrollBar.vertical.policy: QC.ScrollBar.AsNeeded
        QC.ScrollBar.horizontal.policy: QC.ScrollBar.AlwaysOff

        Column {
            id: list
            width: scroll.availableWidth
            spacing: 8

            // Off: the devices and the search wait for the power.
            Rectangle {
                visible: (root.view === "devices" || root.view === "nearby") && BluetoothService.available && !BluetoothService.powered
                width:  list.width
                height: 44
                radius: Theme.rounding.button
                color: Theme.widget.subtleBackground
                Text {
                    anchors { left: parent.left; leftMargin: 12; verticalCenter: parent.verticalCenter }
                    text: "󰂲  " + Translation.tr("Bluetooth is off")
                    color: Theme.widget.textColorDim
                    font.family:    Theme.widget.fontFamily
                    font.pixelSize: Theme.widget.fontSize
                }
                PillButton {
                    anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
                    glyph: "󰐥"
                    text: "Turn on"
                    onClicked: BluetoothService.setPowered(true)
                }
            }

            // Devices
            Repeater {
                model: root.view === "devices" ? BluetoothService.devices : []
                delegate: DeviceCard {
                    required property var modelData
                    width:    list.width
                    device:   modelData
                    expanded: root._open === modelData.address
                    onToggled: root._open = expanded ? "" : modelData.address
                }
            }

            // Nearby: what is searching, and whether the unnamed show.
            Item {
                visible: root.view === "nearby" && BluetoothService.powered
                width:  list.width
                height: 28

                Row {
                    anchors { left: parent.left; leftMargin: 4; verticalCenter: parent.verticalCenter }
                    spacing: 8
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "󰍉"
                        color: Theme.colors.primary
                        font.family:    Theme.widget.fontFamily
                        font.pixelSize: Theme.widget.fontSize
                        SequentialAnimation on opacity {
                            running: BluetoothManager.opened && BluetoothService.adapter !== null && BluetoothService.adapter.discovering
                            loops: Animation.Infinite
                            NumberAnimation { to: 0.3; duration: 700 }
                            NumberAnimation { to: 1;   duration: 700 }
                        }
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: BluetoothService.adapter && BluetoothService.adapter.discovering
                              ? Translation.tr("Searching for devices…") : Translation.tr("Devices in range")
                        color: Theme.widget.textColorDim
                        font.family:    Theme.widget.fontFamily
                        font.pixelSize: Theme.widget.fontSizeSmall
                    }
                }
                PillButton {
                    anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                    glyph: BluetoothManager.showUnnamed ? "󰈈" : "󰈉"
                    text: BluetoothManager.showUnnamed ? "Hide unnamed"
                        : root._unnamed > 0 ? Translation.tr("Show unnamed") + " · " + root._unnamed : "Show unnamed"
                    on: BluetoothManager.showUnnamed
                    onClicked: BluetoothManager.showUnnamed = !BluetoothManager.showUnnamed
                }
            }

            Repeater {
                model: root.view === "nearby" && BluetoothService.powered ? root._nearby : []
                delegate: BluetoothListItem {
                    required property var modelData
                    width:  list.width
                    device: modelData
                    busy:   BluetoothService.busy === modelData.address
                    onActivated:       BluetoothService.pair(modelData.address)
                    onCancelRequested: BluetoothService.cancelPairing(modelData.address)
                }
            }

            // Files
            Repeater {
                model: root.view === "files" ? BluetoothService.transfers : []
                delegate: TransferItem {
                    required property var modelData
                    width:    list.width
                    transfer: modelData
                }
            }

            Text {
                visible: root.view === "files" && BluetoothService.transfers.length === 0
                width: list.width
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
                text: BluetoothService.files
                    ? Translation.tr("No file sent or received yet: send files from a device's card in Devices")
                    : Translation.tr("Files cannot move: BlueZ's obexd is not installed")
                color: Theme.widget.textColorDim
                font.family:    Theme.widget.fontFamily
                font.pixelSize: Theme.widget.fontSize
                topPadding: 40
            }

            // Adapter
            AdapterView {
                visible: root.view === "adapter" && BluetoothService.available
                width: list.width
            }

            Text {
                visible: BluetoothService.powered
                    && (root.view === "devices" && BluetoothService.devices.length === 0
                     || root.view === "nearby" && root._nearby.length === 0)
                width: list.width
                horizontalAlignment: Text.AlignHCenter
                text: root.view === "devices" ? Translation.tr("No paired device: pair one from Nearby")
                    : Translation.tr("Looking for devices…")
                color: Theme.widget.textColorDim
                font.family:    Theme.widget.fontFamily
                font.pixelSize: Theme.widget.fontSize
                topPadding: 40
            }

            Text {
                visible: !BluetoothService.available
                width: list.width
                horizontalAlignment: Text.AlignHCenter
                text: "󰂲  " + Translation.tr("No adapter")
                color: Theme.widget.textColorDim
                font.family:    Theme.widget.fontFamily
                font.pixelSize: Theme.widget.fontSize
                topPadding: 40
            }
        }
    }
}
