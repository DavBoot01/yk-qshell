pragma ComponentBehavior: Bound

import QtQuick

import qs.themes
import qs.services

// ViewTabs — the views of a manager in the middle of the screen, as pills in a row: a glyph, a word, and a
// count where there is something to count. The view shown is `current`; a click emits chosen(id).
//
//   ViewTabs { views: [{ "id": "drives", "icon": "󰋊", "label": "Drives", "count": 2 }]; current: …; onChosen: … }
//
// As glass has it (Theme.glass), the pills sit in a sunken tray, the one shown filled with the accent.
Item {
    id: root

    property var views: []
    property string current: ""

    signal chosen(string id)

    // The view `by` steps away from the current one, round the row.
    function turned(by: int): string {
        const i = root.views.findIndex(v => v.id === root.current)
        return root.views[(i + by + root.views.length) % root.views.length].id
    }

    readonly property bool _glass: Theme.glass.enabled
    readonly property real _pad: root._glass ? 4 : 0

    implicitWidth:  tabs.implicitWidth + root._pad * 2
    implicitHeight: (root._glass ? 32 : 34) + root._pad * 2
    width:  implicitWidth
    height: implicitHeight

    // The tray (glass).
    Well {
        anchors.fill: parent
        visible: root._glass
        radius: 14
    }

    Row {
        id: tabs
        x: root._pad
        y: root._pad
        height: root.height - root._pad * 2
        spacing: 4

        Repeater {
            model: root.views
            delegate: Rectangle {
                id: tab
                required property var modelData
                readonly property bool _active: root.current === modelData.id

                height: tabs.height
                width: tabRow.implicitWidth + 22
                radius: root._glass ? 10 : height / 2
                color: _active ? (root._glass ? Theme.colors.primary : Theme.widget.activeBackground)
                     : tabHover.containsMouse ? Theme.widget.hoverBackground : "transparent"
                Behavior on color { ColorAnimation { duration: Theme.animation.duration } }

                Row {
                    id: tabRow
                    anchors.centerIn: parent
                    spacing: 6
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: tab.modelData.icon
                        color: tab._active && root._glass ? Theme.glass.onAccent
                             : tab.modelData.alert ? Theme.widget.colorCritical : tab._active ? Theme.colors.primary : Theme.widget.textColorDim
                        font.family: Theme.widget.fontFamily
                        font.pixelSize: Theme.widget.fontSize
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: Translation.tr(tab.modelData.label)
                        color: tab._active ? (root._glass ? Theme.glass.onAccent : Theme.widget.textColor)
                             : root._glass ? Theme.glass.textSoft : Theme.widget.textColorDim
                        font.family: Theme.widget.fontFamily
                        font.pixelSize: Theme.widget.fontSizeSmall
                        font.bold: tab._active
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: (tab.modelData.count ?? 0) > 0
                        text: tab.modelData.count ?? ""
                        color: tab._active && root._glass ? Theme.glass.onAccent
                             : tab.modelData.alert ? Theme.widget.colorCritical : root._glass ? Theme.widget.textColorDim : Theme.colors.primary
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
}
