pragma ComponentBehavior: Bound

import QtQuick

import qs.themes
import qs.services

// Field — a labelled line of text, as the network manager's forms have it: its label dim above, the line in
// a rounded box below; `secret` hides what is typed, `hint` shows while it is empty.
Column {
    id: root

    property string label: ""
    property alias text: input.text
    property string hint: ""
    property bool secret: false
    property alias input: input

    signal accepted()

    spacing: 3

    Text {
        visible: root.label !== ""
        text: Translation.tr(root.label)
        color: Theme.widget.textColorDim
        font.family: Theme.widget.fontFamily
        font.pixelSize: Theme.widget.fontSizeSmall - 1
    }

    Rectangle {
        width: root.width
        height: 30
        radius: Theme.rounding.button * 2
        color: Theme.launcher.searchBackground
        border.color: input.activeFocus ? Theme.colors.primary : "transparent"
        border.width: 1

        TextInput {
            id: input
            anchors { left: parent.left; right: parent.right; leftMargin: 10; rightMargin: 10; verticalCenter: parent.verticalCenter }
            clip: true
            color: Theme.widget.textColor
            selectionColor: Theme.widget.activeBackground
            selectByMouse: true
            echoMode: root.secret ? TextInput.Password : TextInput.Normal
            font.family: Theme.widget.fontFamily
            font.pixelSize: Theme.widget.fontSizeSmall
            onAccepted: root.accepted()

            Text {
                anchors.verticalCenter: parent.verticalCenter
                visible: input.text === "" && root.hint !== ""
                text: root.hint
                color: Theme.widget.textColorDim
                font: input.font
            }
        }
    }
}
