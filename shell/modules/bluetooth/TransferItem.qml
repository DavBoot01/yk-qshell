pragma ComponentBehavior: Bound

import QtQuick

import qs.themes
import qs.services
import qs.modules.common

// TransferItem — one file sent or received, in the manager's Files view: which way, its name and the
// device, how far it is, and what can be done with it — give it up while it moves, open the folder of a
// file received.
//
// Props: transfer (as BluetoothService gives it)
Rectangle {
    id: root

    required property var transfer

    readonly property bool _in: transfer.direction === "in"
    readonly property bool _moving: !BluetoothService._ended(transfer)
    readonly property real _done: transfer.size > 0 ? Math.min(1, transfer.transferred / transfer.size) : 0

    implicitWidth:  parent ? parent.width : 0
    implicitHeight: column.implicitHeight + 16
    radius: Theme.rounding.button
    color: Theme.widget.subtleBackground

    Column {
        id: column
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 8 }
        spacing: 6

        Item {
            width: parent.width
            height: Math.max(texts.implicitHeight, actions.height)

            Text {
                id: glyph
                anchors { left: parent.left; verticalCenter: parent.verticalCenter }
                text: root._in ? "󰁅" : "󰁝"
                color: root.transfer.status === "error" ? Theme.widget.colorCritical
                     : root.transfer.status === "complete" ? Theme.colors.primary : Theme.widget.textColorDim
                font.family:    Theme.widget.fontFamily
                font.pixelSize: Theme.widget.fontSizeLarge
            }

            Column {
                id: texts
                anchors { left: glyph.right; leftMargin: 10; right: actions.left; rightMargin: 10; verticalCenter: parent.verticalCenter }
                spacing: 2
                Text {
                    width: parent.width
                    text: root.transfer.name
                    elide: Text.ElideMiddle
                    color: Theme.widget.textColor
                    font.family:    Theme.widget.fontFamily
                    font.pixelSize: Theme.widget.fontSize
                }
                Text {
                    width: parent.width
                    elide: Text.ElideRight
                    readonly property string who: root.transfer.alias || root.transfer.address
                    readonly property string said: root.transfer.status === "complete"
                        ? (root._in ? Translation.tr("received") : Translation.tr("sent"))
                        : root.transfer.status === "error" ? Translation.tr("failed")
                        : root.transfer.status === "cancelled" ? Translation.tr("cancelled")
                        : root.transfer.status === "queued" ? Translation.tr("waiting")
                        : root.transfer.status === "suspended" ? Translation.tr("paused")
                        : Math.round(root._done * 100) + "%"
                    text: (root._in ? Translation.tr("from") : Translation.tr("to")) + " " + who + " · " + said
                        + (root.transfer.size ? " · " + BluetoothGlyphs.size(root.transfer.size) : "")
                    color: root.transfer.status === "error" ? Theme.widget.colorCritical : Theme.widget.textColorDim
                    font.family:    Theme.widget.fontFamily
                    font.pixelSize: Theme.widget.fontSizeSmall
                }
            }

            Row {
                id: actions
                anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                spacing: 6
                PillButton {
                    visible: root._moving
                    glyph: "󰅖"
                    text: "Cancel"
                    onClicked: BluetoothService.cancelTransfer(root.transfer.transfer_id)
                }
                PillButton {
                    visible: root._in && root.transfer.status === "complete" && !!root.transfer.path
                    glyph: "󰉋"
                    text: "Show"
                    onClicked: BluetoothService.showFile(root.transfer.path)
                }
            }
        }

        // How far it is, while it moves.
        Rectangle {
            visible: root._moving
            width: parent.width
            height: 4
            radius: 2
            color: Theme.widget.hoverBackground
            Rectangle {
                width: parent.width * root._done
                height: parent.height
                radius: parent.radius
                color: Theme.colors.primary
                Behavior on width { NumberAnimation { duration: Theme.animation.duration } }
            }
        }
    }
}
