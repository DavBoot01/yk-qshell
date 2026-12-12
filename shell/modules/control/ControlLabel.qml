pragma ComponentBehavior: Bound

import QtQuick

import qs.themes

// ControlLabel — a line above a slider of the control centre: its name, which leads to a page (`picked()`),
// and its share at the end.
Item {
    id: head

    property string label: ""
    property string value: ""

    signal picked()

    width: parent ? parent.width : 0
    height: 22

    Text {
        anchors { left: parent.left; verticalCenter: parent.verticalCenter }
        width: Math.min(implicitWidth, parent.width - share.width - 12)
        elide: Text.ElideRight
        text: head.label
        color: headMouse.containsMouse ? Theme.widget.textColor : (Theme.glass.enabled ? Theme.glass.textSoft : Theme.widget.textColor)
        font.family: Theme.glass.enabled ? Theme.glass.sans : Theme.widget.fontFamily
        font.pixelSize: Theme.widget.fontSize
        font.underline: headMouse.containsMouse
        MouseArea {
            id: headMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: head.picked()
        }
    }
    Text {
        id: share
        anchors { right: parent.right; verticalCenter: parent.verticalCenter }
        text: head.value
        color: (Theme.glass.enabled ? Theme.glass.textSoft : Theme.widget.textColor)
        font.family: Theme.glass.mono
        font.pixelSize: Theme.widget.fontSize
    }
}
