pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell

import qs.themes
import qs.services
import qs.widgets
import qs.containers

// StorageBubble — the drives at a glance, in a speech bubble (BubblePanel) whose tip points at the bar's
// disks chip: opened by a right click on it.
//
//   StorageBubble.open(anchor)
//   StorageBubble.openOn(screenName)   the chip of that screen; `qs ipc call storage bubble`
//
// Every drive, not its partitions: what it is, its size, where its volumes are mounted, or that it holds
// the system; a drive with volumes mounted that are not the system's is unmounted with one click, all of
// them at once. At the foot, the disks manager. Everything goes through StorageService.
BubbleMenu {
    id: root

    contentId: "storage-bubble"
    bodyWidth: 400

    readonly property bool opened: root.shown

    function open(anchor: Item): void { root.show(anchor) }

    // The bar's disks chips, one a screen: `qs ipc call storage bubble` opens the bubble at the focused
    // screen's.
    property var chips: []
    function register(chip: Item): void { root.chips = root.chips.concat([chip]) }
    function unregister(chip: Item): void { root.chips = root.chips.filter(c => c !== chip) }
    function openOn(screenName: string): string {
        if (root.shown) {
            root.hide()
            return "closed"
        }
        const chip = root.chips.find(c => c._resolvedScreen?.name === screenName) ?? root.chips[0]
        if (!chip)
            return "no disks chip in the bar"
        root.show(chip)
        return "opened"
    }
    function close(): void { root.hide() }

    // The drives, the plugged-in first, then by their device.
    readonly property var _drives: StorageService.drives.slice().sort((a, b) =>
        StorageService.isRemovable(b) - StorageService.isRemovable(a) || (a.device ?? "").localeCompare(b.device ?? ""))

    // A drive's devices: its partitions, an unlocked container's cleartext device, the disk itself.
    function _devices(driveId: string): var {
        const own = StorageService.devices.filter(d => d.drive === driveId)
        const paths = own.map(d => d.path)
        const clear = StorageService.devices.filter(d => d.parent && paths.includes(d.parent) && !d.drive)
        return own.concat(clear)
    }
    function _system(driveId: string): bool {
        return root._devices(driveId).some(d => d.hint_system)
    }
    // What can be unmounted: mounted, and not the system's.
    function _mounted(driveId: string): var {
        return root._devices(driveId).filter(d => (d.mountpoints ?? []).length > 0 && !d.hint_system)
    }

    content: Component {
        Column {
            width: parent.width
            spacing: 10

            Text {
                text: "󰋊  " + Translation.tr("Disks")
                color: Theme.widget.textColor
                font.family:    Theme.widget.fontFamily
                font.pixelSize: Theme.widget.fontSize
                font.bold: true
            }

            Repeater {
                model: root._drives
                delegate: Rectangle {
                    id: row
                    required property var modelData
                    readonly property var _mounted: root._mounted(modelData.id)
                    readonly property bool _system: root._system(modelData.id)
                    readonly property bool _busy: StorageService.busy !== "" && row._mounted.some(v => v.path === StorageService.busy)

                    width: parent.width
                    height: 46
                    radius: Theme.rounding.button
                    color: Theme.widget.subtleBackground

                    Text {
                        id: glyph
                        anchors { left: parent.left; leftMargin: 10; verticalCenter: parent.verticalCenter }
                        text: StorageMenu.glyph(row.modelData)
                        color: row.modelData.failing ? Theme.widget.colorCritical
                             : row._mounted.length > 0 || row._system ? Theme.colors.primary : Theme.widget.textColorDim
                        font.family:    Theme.widget.fontFamily
                        font.pixelSize: Theme.widget.fontSize + 2
                    }

                    Column {
                        anchors { left: glyph.right; leftMargin: 10; right: action.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
                        spacing: 2
                        Text {
                            width: parent.width
                            text: [row.modelData.vendor, row.modelData.model].filter(s => s).join(" ") || row.modelData.device
                            color: Theme.widget.textColor
                            font.family:    Theme.widget.fontFamily
                            font.pixelSize: Theme.widget.fontSizeSmall
                            elide: Text.ElideRight
                        }
                        Text {
                            width: parent.width
                            text: [Format.capacity(row.modelData.size),
                                   row._system ? Translation.tr("system") : "",
                                   row._mounted.length > 0 ? row._mounted.map(v => v.mountpoints[0]).join(", ")
                                       : row._system ? "" : Translation.tr("not mounted")].filter(s => s).join("  ·  ")
                            color: Theme.widget.textColorDim
                            font.family:    Theme.widget.fontFamily
                            font.pixelSize: Theme.widget.fontSizeSmall - 1
                            elide: Text.ElideMiddle
                        }
                    }

                    // Unmount every volume of the drive that is mounted and not the system's.
                    Rectangle {
                        id: action
                        anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
                        visible: row._mounted.length > 0
                        width: visible ? actionLabel.implicitWidth + 20 : 0
                        height: 28
                        radius: Theme.rounding.button
                        color: actionArea.containsMouse ? Theme.widget.hoverBackground : Theme.widget.activeBackground
                        Text {
                            id: actionLabel
                            anchors.centerIn: parent
                            text: row._busy ? "󰔟" : Translation.tr("Unmount")
                            color: Theme.widget.textColor
                            font.family:    Theme.widget.fontFamily
                            font.pixelSize: Theme.widget.fontSizeSmall
                        }
                        MouseArea {
                            id: actionArea
                            anchors.fill: parent
                            hoverEnabled: true
                            enabled: !row._busy
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                for (const v of row._mounted)
                                    StorageService.unmount(v.path)
                            }
                        }
                    }
                }
            }

            Text {
                visible: StorageService.lastError !== ""
                width: parent.width
                text: "󰀨  " + StorageService.lastError
                color: Theme.widget.colorCritical
                font.family:    Theme.widget.fontFamily
                font.pixelSize: Theme.widget.fontSizeSmall - 1
                wrapMode: Text.WordWrap
            }

            // The manager.
            Rectangle {
                width: parent.width
                height: 30
                radius: Theme.rounding.button
                color: footArea.containsMouse ? Theme.widget.hoverBackground : "transparent"
                Text {
                    anchors.centerIn: parent
                    text: "󰒓  " + Translation.tr("Open the disks manager")
                    color: Theme.widget.textColorDim
                    font.family:    Theme.widget.fontFamily
                    font.pixelSize: Theme.widget.fontSizeSmall
                }
                MouseArea {
                    id: footArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        // The bubble's own screen, Quickshell's attached window's.
                        const screen = footArea.QsWindow.window?.screen ?? null
                        root.hide()
                        StorageMenu.open(screen, "drives")
                    }
                }
            }
        }
    }
}
