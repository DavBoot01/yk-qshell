pragma ComponentBehavior: Bound

import QtQuick

import qs.themes
import qs.services
import qs.modules.common
import qs.modules.bluetooth

// DriveCard — one drive: what it is, its maker's size, its bus, whether it is failing; its volumes one under
// the other (VolumeRow); and, for one that is plugged in and taken out, eject and power off — which unmount
// what is on it first, as UDisks2 asks.
Rectangle {
    id: root

    required property var drive

    readonly property bool _removable: StorageService.isRemovable(root.drive)
    readonly property var _volumes: StorageService.volumes(root.drive.id)
    readonly property bool _busy: StorageService.busy === root.drive.id

    implicitHeight: column.implicitHeight + 20
    radius: Theme.rounding.button
    color: Theme.widget.subtleBackground
    border.width: root.drive.failing ? 1 : 0
    border.color: Theme.widget.colorCritical

    Column {
        id: column
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 10 }
        spacing: 4

        Item {
            width: parent.width
            height: Math.max(head.implicitHeight, buttons.implicitHeight)

            Text {
                id: glyph
                anchors { left: parent.left; leftMargin: 2; verticalCenter: parent.verticalCenter }
                text: StorageMenu.glyph(root.drive)
                color: root.drive.failing ? Theme.widget.colorCritical : root._removable ? Theme.colors.primary : Theme.widget.textColor
                font.family: Theme.widget.fontFamily
                font.pixelSize: Theme.widget.fontSizeLarge + 6
            }

            Column {
                id: head
                anchors { left: glyph.right; leftMargin: 12; right: buttons.left; rightMargin: 10; verticalCenter: parent.verticalCenter }
                spacing: 2
                Text {
                    width: parent.width
                    text: [root.drive.vendor, root.drive.model].filter(s => s).join(" ") || root.drive.device || root.drive.id
                    color: Theme.widget.textColor
                    font.family: Theme.widget.fontFamily
                    font.pixelSize: Theme.widget.fontSize
                    font.bold: true
                    elide: Text.ElideRight
                }
                Text {
                    width: parent.width
                    text: [root.drive.media_available ? Format.capacity(root.drive.size) : Translation.tr("no media"),
                           (root.drive.bus ?? "").toUpperCase(),
                           root.drive.device,
                           root.drive.failing ? "󰀨 " + Translation.tr("failing") : ""].filter(s => s).join("  ·  ")
                    color: root.drive.failing ? Theme.widget.colorCritical : Theme.widget.textColorDim
                    font.family: Theme.widget.fontFamily
                    font.pixelSize: Theme.widget.fontSizeSmall
                    elide: Text.ElideRight
                }
            }

            Row {
                id: buttons
                anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                spacing: 4
                visible: root._removable && !root._busy
                PillButton {
                    visible: root.drive.ejectable || root.drive.removable
                    glyph: "󰕔"
                    text: "Eject"
                    onClicked: StorageService.eject(root.drive.id)
                }
                PillButton {
                    visible: root.drive.can_power_off
                    glyph: "󰐥"
                    text: "Safely remove"
                    onClicked: StorageService.powerOff(root.drive.id)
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

        Repeater {
            model: root._volumes
            delegate: VolumeRow {
                required property var modelData
                width: column.width
                volume: modelData
                removable: root._removable
            }
        }

        Text {
            visible: root._volumes.length === 0 && root.drive.media_available
            leftPadding: 40
            text: Translation.tr("No volume on it")
            color: Theme.widget.textColorDim
            font.family: Theme.widget.fontFamily
            font.pixelSize: Theme.widget.fontSizeSmall
        }
    }
}
