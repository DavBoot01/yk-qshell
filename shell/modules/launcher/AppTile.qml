pragma ComponentBehavior: Bound

import QtQuick

import qs.themes
import qs.services

// AppTile — one application in a grid: its icon over its name, and a pin in
// the corner when it is pinned (AppLauncher.isPinned). The launcher and the
// favourites panel draw their cells with it.
//
//   left click   → activated()
//   right click  → menuRequested(x, y), where the pointer is, in the tile
//
// The grid draws the selection; the tile only lights up under the pointer
// while it is not the selected one.
Item {
    id: root

    required property var entry
    property bool selected: false

    signal activated()
    signal menuRequested(real x, real y)

    readonly property bool _pinned: AppLauncher.isPinned(root.entry)

    Rectangle {
        anchors.fill:    parent
        anchors.margins: 4
        radius:  Theme.rounding.button * 2
        color:   Theme.widget.hoverBackground
        visible: mouse.containsMouse && !root.selected
    }

    Column {
        anchors.centerIn: parent
        width:   parent.width - 16
        spacing: 8

        Item {
            anchors.horizontalCenter: parent.horizontalCenter
            width:  Theme.launcher.iconSize
            height: Theme.launcher.iconSize

            readonly property string _source: AppLauncher.iconOf(root.entry)

            Image {
                id: icon
                anchors.fill: parent
                visible:  parent._source !== "" && status === Image.Ready
                sourceSize.width:  Theme.launcher.iconSize * 2
                sourceSize.height: Theme.launcher.iconSize * 2
                source:   parent._source
                fillMode: Image.PreserveAspectFit
                asynchronous: true
                smooth: true
            }

            // No icon to show: the name's initial on a tile.
            Rectangle {
                anchors.fill: parent
                visible: !icon.visible
                radius:  Theme.rounding.button * 2
                color:   Theme.widget.activeBackground
                Text {
                    anchors.centerIn: parent
                    text:  root.entry.name.charAt(0).toUpperCase()
                    color: Theme.widget.textColor
                    font.family:    Theme.widget.fontFamily
                    font.pixelSize: Theme.launcher.iconSize / 2
                    font.bold:      true
                }
            }

            // Pinned: a pin over the icon's top right corner.
            Rectangle {
                visible: root._pinned
                anchors { right: parent.right; top: parent.top; rightMargin: -6; topMargin: -6 }
                width:  Theme.launcher.pinSize
                height: Theme.launcher.pinSize
                radius: width / 2
                color:  Theme.colors.primary
                Text {
                    anchors.centerIn: parent
                    text:  "󰐃"
                    color: Theme.colors.background
                    font.family:    Theme.widget.fontFamily
                    font.pixelSize: Theme.launcher.pinSize * 0.6
                }
            }
        }

        Text {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            text:  root.entry.name
            color: Theme.widget.textColor
            font.family:    Theme.widget.fontFamily
            font.pixelSize: Theme.widget.fontSizeSmall
            wrapMode:       Text.Wrap
            maximumLineCount: 2
            elide:          Text.ElideRight
        }
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        cursorShape:  Qt.PointingHandCursor
        onClicked: event => {
            if (event.button === Qt.RightButton)
                root.menuRequested(event.x, event.y)
            else
                root.activated()
        }
    }
}
