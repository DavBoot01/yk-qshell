pragma ComponentBehavior: Bound

import QtQuick

import qs.themes
import qs.widgets

// PowerCard — a card of the power's settings: its title and a line under it, at its end the control that
// turns it all on or off (`control`), and below the rows it holds (its children).
Card {
    id: root

    property string title: ""
    property string about: ""
    property Item control: null
    default property alias rows: body.data

    width: parent ? parent.width : 0
    padding: 18

    readonly property string _sans: Theme.glass.enabled ? Theme.glass.sans : Theme.widget.fontFamily

    Column {
        width: parent.width
        spacing: 14

        Item {
            width: parent.width
            height: Math.max(words.implicitHeight, 30)

            Column {
                id: words
                anchors { left: parent.left; right: parent.right; rightMargin: 150; verticalCenter: parent.verticalCenter }
                spacing: 4
                Text {
                    width: parent.width
                    text: root.title
                    color: Theme.widget.textColor
                    font.family: root._sans
                    font.pixelSize: Theme.widget.fontSize + 1
                    font.bold: true
                }
                Text {
                    width: parent.width
                    visible: text !== ""
                    wrapMode: Text.WordWrap
                    text: root.about
                    color: Theme.widget.textColorDim
                    font.family: root._sans
                    font.pixelSize: Theme.widget.fontSizeSmall + 1
                }
            }
        }

        Column {
            id: body
            width: parent.width
            spacing: 12
        }
    }

    // At the title's end.
    Item {
        id: switchHolder
        anchors { right: parent.right; top: parent.top }
        width: childrenRect.width
        height: childrenRect.height
    }
    onControlChanged: if (root.control) root.control.parent = switchHolder
    Component.onCompleted: if (root.control) root.control.parent = switchHolder
}
