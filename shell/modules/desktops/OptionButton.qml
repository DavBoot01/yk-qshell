pragma ComponentBehavior: Bound

import QtQuick

import qs.themes

// OptionButton — a button of the desktop's options (DesktopOptions, MonitorOptions): a word in a rounded
// box, `selected` for the choice in force; clicked() where it is enabled.
Rectangle {
    id: action
    property string text: ""
    property bool   selected: false
    signal clicked()

    implicitWidth:  label.implicitWidth + 20
    implicitHeight: 28
    radius: Theme.rounding.button
    opacity: action.enabled ? 1 : 0.45
    color: action.selected ? Theme.widget.activeBackground
         : hover.containsMouse && action.enabled ? Theme.widget.hoverBackground
         : Theme.widget.subtleBackground
    Behavior on color { ColorAnimation { duration: 120 } }

    Text {
        id: label
        anchors { fill: parent; leftMargin: 10; rightMargin: 10 }
        verticalAlignment:   Text.AlignVCenter
        horizontalAlignment: Text.AlignHCenter
        text:  action.text
        elide: Text.ElideRight
        color: Theme.widget.textColor
        font.family:    Theme.widget.fontFamily
        font.pixelSize: Theme.widget.fontSizeSmall
    }

    MouseArea {
        id: hover
        anchors.fill: parent
        hoverEnabled: true
        enabled:      action.enabled
        cursorShape:  Qt.PointingHandCursor
        onClicked:    action.clicked()
    }
}
