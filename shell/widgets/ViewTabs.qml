pragma ComponentBehavior: Bound

import QtQuick

import qs.themes
import qs.services

// ViewTabs — the views of a manager in the middle of the screen, as pills in a row: a glyph, a word, and a
// count where there is something to count. The view shown is `current`; a click emits chosen(id).
//
//   ViewTabs { views: [{ "id": "drives", "icon": "󰋊", "label": "Drives", "count": 2 }]; current: …; onChosen: … }
Row {
    id: root

    property var views: []
    property string current: ""

    signal chosen(string id)

    // The view `by` steps away from the current one, round the row.
    function turned(by: int): string {
        const i = root.views.findIndex(v => v.id === root.current)
        return root.views[(i + by + root.views.length) % root.views.length].id
    }

    height: 34
    spacing: 4

    Repeater {
        model: root.views
        delegate: Rectangle {
            id: tab
            required property var modelData
            readonly property bool _active: root.current === modelData.id

            height: root.height
            width: tabRow.implicitWidth + 22
            radius: height / 2
            color: _active ? Theme.widget.activeBackground
                 : tabHover.containsMouse ? Theme.widget.hoverBackground : "transparent"
            Behavior on color { ColorAnimation { duration: Theme.animation.duration } }

            Row {
                id: tabRow
                anchors.centerIn: parent
                spacing: 6
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: tab.modelData.icon
                    color: tab.modelData.alert ? Theme.widget.colorCritical : tab._active ? Theme.colors.primary : Theme.widget.textColorDim
                    font.family: Theme.widget.fontFamily
                    font.pixelSize: Theme.widget.fontSize
                }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: Translation.tr(tab.modelData.label)
                    color: tab._active ? Theme.widget.textColor : Theme.widget.textColorDim
                    font.family: Theme.widget.fontFamily
                    font.pixelSize: Theme.widget.fontSizeSmall
                    font.bold: tab._active
                }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: (tab.modelData.count ?? 0) > 0
                    text: tab.modelData.count ?? ""
                    color: tab.modelData.alert ? Theme.widget.colorCritical : Theme.colors.primary
                    font.family: Theme.widget.fontFamily
                    font.pixelSize: Theme.widget.fontSizeSmall
                    font.bold: true
                }
            }

            MouseArea {
                id: tabHover
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.chosen(tab.modelData.id)
            }
        }
    }
}
