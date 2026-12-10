pragma ComponentBehavior: Bound

import QtQuick

import qs.themes
import qs.services
import qs.modules.common

// PairingCard — a pairing waiting for the person: the code to confirm or to type on the device, or a field
// for the PIN or the passkey the device asks for, and the answer. Hidden while no pairing waits.
//
// Everything comes from BluetoothService.pairing; the code typed goes back in the answer and is kept
// nowhere here.
Rectangle {
    id: root

    readonly property var p: BluetoothService.pairing
    readonly property bool needsCode: p !== null && (p.kind === "pin" || p.kind === "passkey")

    visible: p !== null
    implicitHeight: visible ? column.implicitHeight + 16 : 0
    radius: Theme.rounding.button
    color: Qt.rgba(Theme.widget.colorWarn.r, Theme.widget.colorWarn.g, Theme.widget.colorWarn.b, 0.15)

    function _answer(accept: bool): void {
        BluetoothService.answerPairing(accept, code.text)
        code.text = ""
    }

    Column {
        id: column
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 8 }
        spacing: 6

        Row {
            width: parent.width
            spacing: 8

            Text {
                id: lock
                text: "󰌆"
                color: Theme.widget.colorWarn
                font.family:    Theme.widget.fontFamily
                font.pixelSize: Theme.widget.fontSize
            }
            Text {
                width: parent.width - lock.width - parent.spacing
                wrapMode: Text.WordWrap
                readonly property var p: root.p
                text: !p ? ""
                    : (p.alias || p.address) + ": "
                      + (p.kind === "confirm" ? Translation.tr("does the code match?")
                       : p.kind === "pin" ? Translation.tr("enter the PIN")
                       : p.kind === "passkey" ? Translation.tr("enter the passkey")
                       : p.kind === "display-passkey" || p.kind === "display-pin"
                         ? Translation.tr("type this code on the device:")
                       : p.kind === "service" ? Translation.tr("allow it to use a service?")
                       : Translation.tr("allow the connection?"))
                color: Theme.widget.textColor
                font.family:    Theme.widget.fontFamily
                font.pixelSize: Theme.widget.fontSize
            }
        }

        // The code both sides show, or the one to type on the device.
        Text {
            readonly property string shown: root.p ? (root.p.passkey ?? root.p.pin ?? "") : ""
            visible: shown !== ""
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            text: shown.length === 6 ? shown.substring(0, 3) + " " + shown.substring(3) : shown
            color: Theme.widget.textColor
            font.family:    Theme.widget.fontFamily
            font.pixelSize: Theme.widget.fontSizeLarge + 6
            font.bold: true
            font.letterSpacing: 2
        }

        Rectangle {
            visible: root.needsCode
            width: parent.width; height: 28
            radius: Theme.rounding.button
            color: Theme.widget.subtleBackground
            TextInput {
                id: code
                anchors { fill: parent; leftMargin: 8; rightMargin: 8 }
                verticalAlignment: TextInput.AlignVCenter
                color: Theme.widget.textColor
                font.family:    Theme.widget.fontFamily
                font.pixelSize: Theme.widget.fontSize
                maximumLength: root.p && root.p.kind === "passkey" ? 6 : 16
                inputMethodHints: root.p && root.p.kind === "passkey" ? Qt.ImhDigitsOnly : Qt.ImhNone
                validator: RegularExpressionValidator {
                    regularExpression: root.p && root.p.kind === "passkey" ? /[0-9]{0,6}/ : /.{0,16}/
                }
                focus: root.needsCode
                onAccepted: root._answer(true)
            }
        }

        Row {
            visible: root.p !== null && root.p.answers
            spacing: 6
            PillButton {
                width: 86
                text: root.p && root.p.kind === "confirm" ? "Confirm" : "Accept"
                on: true
                onClicked: root._answer(true)
            }
            PillButton {
                width: 86
                text: "Reject"
                onClicked: root._answer(false)
            }
        }
    }
}
