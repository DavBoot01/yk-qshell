import QtQuick

import qs.themes
import qs.services

// SearchBox — the search line at the top of a list: a glyph, the text, a hint while it is empty, and a
// cross that empties it. Esc empties it first, and only then is left to close the manager.
Rectangle {
    id: root

    property alias text: input.text
    property string hint: "Search"
    property alias input: input

    signal accepted()

    implicitHeight: 32
    radius: height / 2
    color: Theme.launcher.searchBackground
    border.color: input.activeFocus ? Theme.colors.primary : "transparent"
    border.width: 1

    Text {
        id: glyph
        anchors { left: parent.left; leftMargin: 12; verticalCenter: parent.verticalCenter }
        text: "󰍉"
        color: Theme.widget.textColorDim
        font.family: Theme.widget.fontFamily
        font.pixelSize: Theme.widget.fontSize
    }

    TextInput {
        id: input
        anchors { left: glyph.right; leftMargin: 8; right: clear.left; rightMargin: 6; verticalCenter: parent.verticalCenter }
        clip: true
        color: Theme.widget.textColor
        selectionColor: Theme.widget.activeBackground
        selectByMouse: true
        font.family: Theme.widget.fontFamily
        font.pixelSize: Theme.widget.fontSizeSmall
        onAccepted: root.accepted()
        Keys.onEscapePressed: event => {
            if (input.text !== "") {
                input.text = ""
                event.accepted = true
            } else {
                event.accepted = false
            }
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: input.text === ""
            text: Translation.tr(root.hint)
            color: Theme.widget.textColorDim
            font: input.font
        }
    }

    Text {
        id: clear
        anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
        visible: input.text !== ""
        text: "󰅖"
        color: Theme.widget.textColorDim
        font.family: Theme.widget.fontFamily
        font.pixelSize: Theme.widget.fontSizeSmall
        MouseArea {
            anchors { fill: parent; margins: -6 }
            cursorShape: Qt.PointingHandCursor
            onClicked: input.text = ""
        }
    }
}
