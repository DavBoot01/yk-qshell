pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Wayland

import qs.themes

// CenterOverlay — a panel in the middle of the screen, over a dimmed desktop.
//
// Driven by PanelManager (panel id "center-overlay"); infrastructure in
// OverlayPanel, edge "center". It takes the keyboard as soon as it opens, so
// what it shows can be typed into at once (the launcher's search).
//
//   PanelManager.toggle("center-overlay", "apps", Component { AppLauncherPanel {} }, screen)
//
// Unlike the centre dropdown and the right panel, it never grows out of the
// bar: it is the same window whatever the bar's shape.
OverlayPanel {
    id: overlay

    panelId: "center-overlay"
    edge:    "center"

    readonly property real _screenWidth:  overlay.screen ? overlay.screen.width  : 1280
    readonly property real _screenHeight: overlay.screen ? overlay.screen.height : 800

    panelWidth: Math.round(Math.max(Theme.launcher.minWidth,
        Math.min(Theme.launcher.maxWidth, overlay._screenWidth * Theme.launcher.widthFraction)))
    panelHeight: Math.round(Math.max(Theme.launcher.minHeight,
        Math.min(Theme.launcher.maxHeight, overlay._screenHeight * Theme.launcher.heightFraction)))
    scaleFrom: Theme.launcher.scaleFrom

    panelColor:        Theme.launcher.background
    topLeftRadius:     Theme.launcher.radius
    topRightRadius:    Theme.launcher.radius
    bottomLeftRadius:  Theme.launcher.radius
    bottomRightRadius: Theme.launcher.radius
    contentMargin:     Theme.launcher.padding

    dimOpacity: Theme.launcher.dimOpacity
    dimColor:   Theme.launcher.dimColor

    keyboardFocus: WlrKeyboardFocus.Exclusive

    shadowEnabled: Theme.launcher.shadowEnabled
    shadowRadius:  Theme.launcher.shadowRadius
    shadowColor:   Theme.launcher.shadowColor
    shadowOffsetX: Theme.launcher.shadowOffsetX
    shadowOffsetY: Theme.launcher.shadowOffsetY
}
