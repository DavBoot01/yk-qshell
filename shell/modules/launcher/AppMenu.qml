pragma ComponentBehavior: Bound

import QtQuick

import qs.themes
import qs.services

// AppMenu — an application's menu, opened by a right click on its tile.
//
// It fills the panel it is put in, over everything else (z), and catches the
// clicks outside it to close itself. Its entries:
//   Pin to favourites / Unpin from favourites
//
//   AppMenu { id: menu; anchors.fill: parent }
//   …  onMenuRequested: (x, y) => menu.openAt(entry, mapToItem(menu, x, y))
Item {
    id: root
    z: 90

    // The application whose menu is open, or null.
    property var entry: null
    readonly property bool opened: root.entry !== null

    function openAt(entry, point): void {
        root._at = point
        root.entry = entry
    }

    function close(): void {
        root.entry = null
    }

    property point _at: Qt.point(0, 0)

    visible: root.opened

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: root.close()
    }

    Rectangle {
        id: box

        readonly property var entries: {
            const e = root.entry
            if (!e)
                return []
            const pinned = AppLauncher.isPinned(e)
            return [{ text: Translation.tr(pinned ? "Unpin from favorites" : "Pin to favorites"),
                      glyph: pinned ? "󰐄" : "󰐃",
                      act: () => AppLauncher.togglePin(e) }]
        }

        x: Math.max(0, Math.min(root._at.x, root.width - width - 8))
        y: Math.max(0, Math.min(root._at.y, root.height - height - 8))
        width: Math.max(180, column.implicitWidth + 12)
        height: column.implicitHeight + 12
        radius: Theme.rounding.card
        color: Theme.bubble.background
        border.width: 1
        border.color: Theme.colors.outline

        Column {
            id: column
            x: 6
            y: 6
            width: box.width - 12

            Repeater {
                model: box.entries

                delegate: Rectangle {
                    id: item

                    required property var modelData

                    width: column.width
                    implicitWidth: label.implicitWidth + glyph.implicitWidth + 24
                    height: 28
                    radius: Theme.rounding.button
                    color: itemMouse.containsMouse ? Theme.widget.hoverBackground : "transparent"

                    Text {
                        id: glyph
                        anchors { left: parent.left; leftMargin: 8; verticalCenter: parent.verticalCenter }
                        text: item.modelData.glyph
                        color: Theme.widget.textColorDim
                        font.family: Theme.widget.fontFamily
                        font.pixelSize: Theme.widget.fontSizeSmall
                    }

                    Text {
                        id: label
                        anchors { left: glyph.right; leftMargin: 8; right: parent.right; rightMargin: 8
                                  verticalCenter: parent.verticalCenter }
                        text: item.modelData.text
                        color: Theme.widget.textColor
                        font.family: Theme.widget.fontFamily
                        font.pixelSize: Theme.widget.fontSizeSmall
                    }

                    MouseArea {
                        id: itemMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            item.modelData.act()
                            root.close()
                        }
                    }
                }
            }
        }
    }
}
