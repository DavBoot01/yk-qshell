pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Wayland

import qs.themes

// WindowThumb — one window in the Overview: its live picture, or its class where there is none; ringed while
// hovered or picked by the search, faded while the search leaves it out, dimmed while it is dragged.
//
// The Overview hands it what it knows (the toplevel, whether it is picked, matches, is dragged) and is told
// what happens: a drag begun and ended, a click, a right click where `takesMenu`. A drag moves `ghost`, the
// Overview's item that follows the pointer; the Overview says what is dragged when told it began.
//
//   WindowThumb { w: modelData; ghost: ghost; onActivated: … }
Rectangle {
    id: thumb

    // The window as DesktopWindows gives it: address, class, size, and home and sticky.
    required property var w
    property var  toplevel: null
    // The picture is taken only while this is true: while the Overview is open.
    property bool capturing: false
    property bool picked:   false
    property bool matches:  true
    property bool dragged:  false
    // The item that follows the pointer while a window is dragged; null: it is not dragged.
    property Item ghost: null
    // Badges for the monitor it goes back to and for a sticky window.
    property bool badges: false
    // A right click is reported (menuAsked) rather than ignored.
    property bool takesMenu: false
    property int  labelSize: 9

    signal dragStarted()
    signal dragEnded()
    // A right click, at `at` in the thumb's coordinates.
    signal menuAsked(point at)
    signal activated()

    radius: 2
    color: Theme.colors.surface
    border.width: area.containsMouse || thumb.picked ? 2 : 1
    border.color: area.containsMouse || thumb.picked ? Theme.colors.primary : Theme.colors.outline
    opacity: thumb.dragged ? 0.35 : thumb.matches ? 1 : 0.18

    ScreencopyView {
        id: picture
        anchors { fill: parent; margins: 1 }
        captureSource: thumb.capturing ? thumb.toplevel : null
        live: true
        visible: picture.hasContent
    }

    Text {
        anchors.centerIn: parent
        width: parent.width - 4
        visible: !picture.hasContent
        text: thumb.w.class || "?"
        horizontalAlignment: Text.AlignHCenter
        elide: Text.ElideRight
        color: Theme.widget.textColorDim
        font.family: Theme.widget.fontFamily
        font.pixelSize: thumb.labelSize
    }

    // ── The monitor it goes back to ───────────────────────────────────────────
    Rectangle {
        visible: thumb.badges && !!thumb.w.home && thumb.width > 24 && thumb.height > 16
        anchors { left: parent.left; top: parent.top; margins: 2 }
        width: Math.min(homeLabel.implicitWidth + 6, thumb.width - 4)
        height: homeLabel.implicitHeight + 2
        radius: 2
        color: Theme.colors.primary
        opacity: 0.9

        Text {
            id: homeLabel
            anchors { fill: parent; leftMargin: 3; rightMargin: 3 }
            verticalAlignment: Text.AlignVCenter
            text: "↩ " + (thumb.w.home ?? "")
            elide: Text.ElideRight
            color: Theme.colors.surface
            font.family: Theme.widget.fontFamily
            font.pixelSize: 9
        }
    }

    // ── On every desktop of its monitor ───────────────────────────────────────
    Rectangle {
        visible: thumb.badges && thumb.w.sticky === true && thumb.width > 16 && thumb.height > 16
        anchors { right: parent.right; top: parent.top; margins: 2 }
        width: pinLabel.implicitWidth + 6
        height: pinLabel.implicitHeight + 2
        radius: 2
        color: Theme.colors.primary
        opacity: 0.9

        Text {
            id: pinLabel
            anchors.centerIn: parent
            text: "󰐃"
            color: Theme.colors.surface
            font.family: Theme.widget.fontFamily
            font.pixelSize: 10
        }
    }

    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: thumb.takesMenu ? Qt.LeftButton | Qt.RightButton : Qt.LeftButton
        cursorShape: thumb.dragged ? Qt.ClosedHandCursor : Qt.PointingHandCursor
        drag.target: thumb.ghost
        drag.threshold: 6

        property bool moved: false

        onPressed: m => {
            area.moved = false
            if (m.button === Qt.RightButton || !thumb.ghost) {
                area.drag.target = null
                return
            }
            area.drag.target = thumb.ghost
            const p = thumb.mapToItem(thumb.ghost.parent, 0, 0)
            thumb.ghost.x = p.x
            thumb.ghost.y = p.y
            thumb.ghost.Drag.hotSpot.x = m.x
            thumb.ghost.Drag.hotSpot.y = m.y
        }
        onPositionChanged: {
            if (area.drag.active && !area.moved) {
                area.moved = true
                thumb.dragStarted()
            }
        }
        onReleased: {
            if (area.moved)
                thumb.ghost.Drag.drop()
            thumb.dragEnded()
        }
        onClicked: m => {
            if (area.moved)
                return
            if (m.button === Qt.RightButton)
                thumb.menuAsked(Qt.point(m.x, m.y))
            else
                thumb.activated()
        }
    }
}
