pragma ComponentBehavior: Bound

import QtQuick

import qs.themes
import qs.widgets

// ControlTile — a switch of the control centre: its glyph, its name and its state below. On, it is filled
// with its colour (`ink`); off, sunk into the glass (Well). A click on it switches it (`toggled()`); where it
// leads further (`detail`), the arrow at its end opens that (`detailed()`).
Item {
    id: root

    property string glyph: ""
    property string title: ""
    property string subtitle: ""
    property bool on: false
    property bool available: true
    property color ink: Theme.colors.primary
    // It leads further: the arrow shows.
    property bool detail: false

    signal toggled()
    signal detailed()

    readonly property bool _glass: Theme.glass.enabled
    readonly property color _text: root.on ? Theme.glass.onAccent : Theme.widget.textColor

    implicitHeight: 64
    opacity: root.available ? 1 : 0.45

    Well {
        anchors.fill: parent
        visible: root._glass && !root.on
        radius: 16
    }
    Rectangle {
        anchors.fill: parent
        radius: 16
        visible: root.on || !root._glass
        color: root.on ? root.ink : Theme.widget.subtleBackground
        Behavior on color { ColorAnimation { duration: Theme.animation.duration } }
    }
    Rectangle {
        anchors.fill: parent
        radius: 16
        color: root.on ? Qt.rgba(1, 1, 1, 0.12) : Theme.widget.hoverBackground
        visible: tap.containsMouse && root.available
    }

    Text {
        id: icon
        anchors { left: parent.left; leftMargin: 16; verticalCenter: parent.verticalCenter }
        width: 22
        horizontalAlignment: Text.AlignHCenter
        text: root.glyph
        color: root._text
        font.family: Theme.widget.fontFamily
        font.pixelSize: 19
    }
    Column {
        anchors { left: icon.right; leftMargin: 12; right: arrow.left; rightMargin: 2; verticalCenter: parent.verticalCenter }
        spacing: 2
        Text {
            width: parent.width
            elide: Text.ElideRight
            text: root.title
            color: root._text
            font.family: root._glass ? Theme.glass.sans : Theme.widget.fontFamily
            font.pixelSize: Theme.widget.fontSize
            font.bold: true
        }
        Text {
            width: parent.width
            elide: Text.ElideRight
            visible: text !== ""
            text: root.subtitle
            color: root.on ? Qt.rgba(root._text.r, root._text.g, root._text.b, 0.75) : Theme.widget.textColorDim
            font.family: root._glass ? Theme.glass.sans : Theme.widget.fontFamily
            font.pixelSize: Theme.widget.fontSizeSmall + 1
        }
    }

    MouseArea {
        id: tap
        anchors.fill: parent
        enabled: root.available
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.toggled()
    }

    // Where it leads further: above the switch, at its end.
    Rectangle {
        id: arrow
        visible: root.detail
        anchors { right: parent.right; rightMargin: 4; verticalCenter: parent.verticalCenter }
        width: root.detail ? 24 : 0
        height: 40
        radius: 10
        color: arrowTap.containsMouse ? (root.on ? Qt.rgba(0, 0, 0, 0.12) : Theme.widget.hoverBackground) : "transparent"
        Text {
            anchors.centerIn: parent
            text: "󰅂"
            color: root._text
            opacity: 0.8
            font.family: Theme.widget.fontFamily
            font.pixelSize: Theme.widget.fontSize + 2
        }
        MouseArea {
            id: arrowTap
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.detailed()
        }
    }
}
