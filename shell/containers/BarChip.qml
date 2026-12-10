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
// Set panelId + panelContentId + panelContent to make the chip open/close an
// overlay panel when clicked.  The chip automatically highlights when its panel
// is the active one.
//
//   BarChip {
//       panelId:        "center-dropdown"
//       panelContentId: "network"
//       panelContent:   Component { NetworkDetailPanel {} }
//       content: Component { NetworkWidget { … } }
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
    property string    panelId:        ""
    property string    panelContentId: ""
    property Component panelContent:   null

    // A right click: what the chip offers beside its panel (a bubble, a menu); emitted only where the chip
    // says it takes one.
    property bool takesRightClick: false
    signal rightClicked()

    // A left click the chip handles itself (a bubble), in place of a panel: emitted only where it says so.
    property bool takesClick: false
    signal clicked()

    // True when this chip's panel slot is currently the active one.
    readonly property bool panelActive: panelContent !== null
        && PanelManager.activePanelId   === root.panelId
        && PanelManager.activeContentId === root.panelContentId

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
        color:        Theme.widget.activeBackground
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
        enabled:      root.panelContent !== null || root.takesClick
        cursorShape:  Qt.PointingHandCursor
        hoverEnabled: true
        acceptedButtons: root.takesRightClick ? Qt.LeftButton | Qt.RightButton : Qt.LeftButton

        property bool _hovered: false
        onEntered: _hovered = true
        onExited:  _hovered = false

        onClicked: mouse => {
            if (mouse.button === Qt.RightButton) {
                root.rightClicked()
                return
            }
            if (root.takesClick) {
                root.clicked()
                return
            }
            PanelManager.toggle(root.panelId, root.panelContentId, root.panelContent, root._resolvedScreen)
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
