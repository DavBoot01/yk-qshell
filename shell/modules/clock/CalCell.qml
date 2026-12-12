pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import qs.themes

// CalCell — a day, a month or a year: today's filled, the selected one ringed.
//
// As glass has it (Theme.glass): a rounded square, today's filled with the accent and glowing, the
// weekend's days in a light accent, the numbers in the monospace font, the dot of a day with events cyan.
Item {
    id: c
    property alias text: label.text
    property bool round:   false
    property bool outside: false
    property bool current: false
    property bool chosen:  false
    // A day with events: a dot below the number.
    property bool marked:  false
    // A Saturday or a Sunday.
    property bool weekend: false
    signal clicked()

    readonly property bool _glass: Theme.glass.enabled
    readonly property color _accent: Theme.colors.primary

    RectangularShadow {
        anchors.fill: box
        visible: c._glass && c.current
        radius: box.radius
        blur: 16
        color: Qt.rgba(c._accent.r, c._accent.g, c._accent.b, 0.5)
    }
    Rectangle {
        id: box
        anchors.centerIn: parent
        anchors.verticalCenterOffset: c._glass && c.round ? -3 : 0
        height: c.round ? Math.min(parent.width, parent.height) - (c._glass ? 8 : 2) : parent.height - 4
        width:  c.round ? height : parent.width - 8
        radius: c._glass ? (c.round ? 9 : 12) : c.round ? height / 2 : 10
        color: c.current ? (c._glass ? c._accent : Qt.rgba(c._accent.r, c._accent.g, c._accent.b, 0.22))
             : cellMouse.containsMouse ? Theme.widget.hoverBackground : "transparent"
        border.width: c.chosen && !(c._glass && c.current) ? 1.5 : 0
        border.color: Theme.colors.primary
        Behavior on color { ColorAnimation { duration: 120 } }
    }

    Text {
        id: label
        anchors.centerIn: box
        color: c._glass && c.current ? Theme.glass.onAccent
             : c.current || c.chosen ? Theme.colors.primary
             : c._glass && c.weekend ? Qt.lighter(c._accent, 1.3)
             : Theme.widget.textColor
        opacity: c.outside ? 0.35 : 1
        font.family:    c._glass ? Theme.glass.mono : Theme.widget.fontFamily
        font.pixelSize: c.round ? Theme.widget.fontSizeSmall + (c._glass ? 1 : 0) : Theme.widget.fontSize
        font.bold:      c.current
        font.weight:    c.current ? Font.Bold : c._glass && !c.outside ? Font.DemiBold : Font.Normal
    }

    Rectangle {
        visible: c.marked && !(c._glass && c.current)
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: c._glass && c.round ? box.bottom : label.bottom
        anchors.topMargin: c._glass && c.round ? 2 : -1
        width: 4
        height: 4
        radius: 2
        color: c._glass ? Theme.glass.cyan : Theme.colors.primary
        opacity: c.outside ? 0.35 : 0.9
    }

    MouseArea {
        id: cellMouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape:  Qt.PointingHandCursor
        onClicked:    c.clicked()
    }
}
