pragma ComponentBehavior: Bound

import QtQuick
import Quickshell

import qs.themes
import qs.services

// BarChip — per-item visual wrapper inside a BarPill.
//
// Provides individual background, border, and radius for a single widget.
// Multiple chips coexist inside the same pill, each with its own chrome.
//
// ── Panel trigger (optional) ──────────────────────────────────────────────────
// Set `page` to make a click open or close that page of a panel ("audio", "system"…: PanelManager knows
// which panel holds it), or `menu` to toggle a manager (a CenterMenu: WeatherMenu…). The chip highlights
// while what it opens is shown.
//
//   BarChip {
//       page:    "audio"
//       content: Component { AudioWidget { … } }
//   }
//
// ── Look ──────────────────────────────────────────────────────────────────────
//   No chrome of its own unless `filled` (Theme.bar.chip.filled): then a background and a border.
//
// ── Sizing ────────────────────────────────────────────────────────────────────
//   Width  = contentLoader.implicitWidth + horizontalPadding * 2
//   Height = contentLoader.implicitHeight
Item {
    id: root

    required property Component content

    // ── Visual style ──────────────────────────────────────────────────────────
    property bool   filled:            Theme.bar.chip.filled
    property color  background:        Theme.bar.chip.background
    property color  borderColor:       Theme.bar.chip.borderColor
    property real   borderWidth:       Theme.bar.chip.borderWidth
    property real   radius:            Theme.bar.chip.radius
    property real   horizontalPadding: Theme.bar.chip.horizontalPadding

    // ── Panel trigger (optional) ──────────────────────────────────────────────
    // Leave empty/null to keep the chip non-interactive.
    property string     page: ""
    property CenterMenu menu: null

    // In a group that opens a page of its own (the control centre; BarZone sets it): a chip that opens a
    // page opens that one with a left click, and its own with a right click — unless it takes the right
    // click. One that opens a manager (an alert) or handles its clicks keeps them.
    property string groupPage: ""
    readonly property bool _grouped: root.groupPage !== "" && root.page !== ""

    // A right click: what the chip offers beside its panel (a bubble, a menu); emitted only where the chip
    // says it takes one.
    property bool takesRightClick: false
    signal rightClicked()

    // A left click the chip handles itself (a bubble), in place of a panel: emitted only where it says so.
    property bool takesClick: false
    signal clicked()

    // True when this chip's panel slot is currently the active one.
    readonly property bool panelActive: root.menu !== null ? root.menu.opened
        : root.page !== "" && PanelManager.isPageOpen(root.page)

    // Screen of the window hosting this chip (the per-screen bar window),
    // so overlays open only on the screen where the click happened.
    // Quickshell's own attached window, whose screen is a ShellScreen, as the panels take it; Qt's
    // Window.window gives a QScreen, which a panel cannot take, and the panel stayed on the first screen.
    readonly property var _resolvedScreen: root.QsWindow.window?.screen ?? null

    implicitWidth:  contentLoader.implicitWidth  + horizontalPadding * 2
    implicitHeight: contentLoader.implicitHeight

    // ── Background ────────────────────────────────────────────────────────────
    Rectangle {
        anchors.fill: parent
        radius: root.radius

        visible: root.filled
        color: root.background
        border.color: root.borderColor
        border.width: root.borderWidth
    }

    // Active-state overlay — visible when this chip's panel is open.
    Rectangle {
        anchors.fill: parent
        radius:       root.radius
        color:        Theme.glass.enabled ? Theme.glass.selectFill : Theme.widget.activeBackground
        border.width: Theme.glass.enabled ? 1 : 0
        border.color: Theme.glass.selectBorder
        visible:      root.panelActive

        Behavior on opacity { NumberAnimation { duration: Theme.animation.duration } }
    }

    // ── Content ───────────────────────────────────────────────────────────────
    Loader {
        id: contentLoader
        anchors.centerIn: parent
        sourceComponent: root.content
    }

    // ── Interaction ───────────────────────────────────────────────────────────
    // Enabled only when a PanelManager panel is wired.
    MouseArea {
        anchors.fill: parent
        enabled:      root.page !== "" || root.menu !== null || root.takesClick
        cursorShape:  Qt.PointingHandCursor
        hoverEnabled: true
        acceptedButtons: root.takesRightClick || root._grouped ? Qt.LeftButton | Qt.RightButton : Qt.LeftButton

        property bool _hovered: false
        onEntered: _hovered = true
        onExited:  _hovered = false

        onClicked: mouse => {
            if (root._grouped && mouse.button === Qt.LeftButton) {
                PanelManager.togglePage(root.groupPage, root._resolvedScreen)
                return
            }
            if (mouse.button === Qt.RightButton && (root.takesRightClick || !root._grouped)) {
                root.rightClicked()
                return
            }
            if (root.takesClick) {
                root.clicked()
                return
            }
            if (root.menu !== null)
                root.menu.toggle(root._resolvedScreen)
            else
                PanelManager.togglePage(root.page, root._resolvedScreen)
        }

        // Subtle hover tint
        Rectangle {
            anchors.fill: parent
            radius:       root.radius
            color:        Theme.widget.hoverBackground
            visible:      parent._hovered && !root.panelActive
        }
    }
}
