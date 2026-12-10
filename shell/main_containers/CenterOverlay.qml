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
//   PanelManager.toggle("center-overlay", "apps",      Component { AppLauncherPanel {} }, screen)
//   PanelManager.toggle("center-overlay", "favorites", Component { FavoritesPanel {} },   screen)
//
// Unlike the centre dropdown and the right panel, it never grows out of the
// bar: it is the same window whatever the bar's shape.
OverlayPanel {
    id: overlay

    panelId: "center-overlay"
    edge:    "center"

    readonly property real _screenWidth:  overlay.screen ? overlay.screen.width  : 1280
    readonly property real _screenHeight: overlay.screen ? overlay.screen.height : 800

    // A content that states `preferredWidth` and `preferredHeight` (the
    // favourites) gets a panel of that size, within the screen; any other
    // (the launcher) a share of the screen.
    readonly property var _wants: overlay.loadedContent
    readonly property bool _sized: !!overlay._wants
        && overlay._wants.preferredWidth > 0 && overlay._wants.preferredHeight > 0

    panelWidth: overlay._sized
        ? Math.round(Math.min(overlay._wants.preferredWidth + Theme.launcher.padding * 2, overlay._screenWidth - 40))
        : Math.round(Math.max(Theme.launcher.minWidth,
            Math.min(Theme.launcher.maxWidth, overlay._screenWidth * Theme.launcher.widthFraction)))
    panelHeight: overlay._sized
        ? Math.round(Math.min(overlay._wants.preferredHeight + Theme.launcher.padding * 2, overlay._screenHeight - 40))
        : Math.round(Math.max(Theme.launcher.minHeight,
            Math.min(Theme.launcher.maxHeight, overlay._screenHeight * Theme.launcher.heightFraction)))
    scaleFrom: Theme.launcher.scaleFrom

    // From one face of the launcher to the other, the panel grows or shrinks
    // to the new one; opening and closing keep their own animation.
    Behavior on panelWidth {
        enabled: overlay._progress >= 1
        NumberAnimation { duration: Theme.animation.durationLong; easing.type: Easing.OutCubic }
    }
    Behavior on panelHeight {
        enabled: overlay._progress >= 1
        NumberAnimation { duration: Theme.animation.durationLong; easing.type: Easing.OutCubic }
    }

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
