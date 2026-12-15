pragma ComponentBehavior: Bound

import QtQuick

import qs.themes
import qs.services
import qs.widgets

// AppearancePanel — the choices of Appearance, a card each: what it sets, a line on it, and its control.
//
//   Workspaces per row   the bar's workspaces in rows: at most so many in a row (Segments), all in one
FocusScope {
    id: root

    signal done()

    focus: true

    readonly property real preferredWidth: 720
    readonly property real preferredHeight: 420

    Keys.onPressed: event => {
        if (event.key === Qt.Key_Escape) {
            root.done()
            event.accepted = true
        }
    }

    readonly property string _sans: Theme.glass.enabled ? Theme.glass.sans : Theme.widget.fontFamily

    Column {
        width: parent.width
        spacing: 12

        Text {
            text: Translation.tr("The bar").toUpperCase()
            color: Theme.widget.textColorDim
            font.family: root._sans
            font.pixelSize: Theme.widget.fontSizeSmall
            font.bold: true
            font.letterSpacing: 0.8
        }

        Card {
            width: parent.width
            padding: 18

            Item {
                width: parent.width
                height: Math.max(words.implicitHeight, perRow.implicitHeight)

                Column {
                    id: words
                    anchors { left: parent.left; right: perRow.left; rightMargin: 20; verticalCenter: parent.verticalCenter }
                    spacing: 4
                    Text {
                        width: parent.width
                        text: Translation.tr("Workspaces per row")
                        color: Theme.widget.textColor
                        font.family: root._sans
                        font.pixelSize: Theme.widget.fontSize + 1
                        font.bold: true
                    }
                    Text {
                        width: parent.width
                        wrapMode: Text.WordWrap
                        text: Translation.tr("At most so many in a row, the rest in the rows below; the squares shrink to fit the bar.")
                        color: Theme.widget.textColorDim
                        font.family: root._sans
                        font.pixelSize: Theme.widget.fontSizeSmall + 1
                    }
                }

                Segments {
                    id: perRow
                    anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                    options: [
                        { "id": 0, "label": "All" },
                        { "id": 2, "label": "2" },
                        { "id": 3, "label": "3" },
                        { "id": 4, "label": "4" },
                        { "id": 5, "label": "5" },
                        { "id": 6, "label": "6" }
                    ]
                    current: Appearance.desktopsPerRow
                    onChosen: id => Appearance.setDesktopsPerRow(id)
                }
            }
        }
    }
}
