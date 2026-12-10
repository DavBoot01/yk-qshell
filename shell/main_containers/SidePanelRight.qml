pragma ComponentBehavior: Bound

import QtQuick

import qs.themes

// SidePanelRight — the panel below the bar's right side: audio, Wi-Fi, Bluetooth, the clock, power
// (RightPanel), opened by the right chips with PanelManager.toggle("side-right", page, …).
//
// A window of its own (OverlayPanel), as wide as the theme says whatever the bar's width. Its height fits
// the page it shows (`preferredHeight`), no less than `minHeight` and no more than `heightFraction` of the
// screen; past that the page scrolls. From one page to another it reshapes to the new one.
OverlayPanel {
    id: side

    panelId:   "side-right"
    placement: "top"
    align:     "right"
    topInset:  Theme.sizes.barHeight + Theme.sidePanel.gap
    margin:    Theme.sidePanel.margin

    readonly property real _screenHeight: side.screen ? side.screen.height : 800
    readonly property real _fit: side.loadedContent && side.loadedContent.preferredHeight > 0
        ? side.loadedContent.preferredHeight + Theme.sidePanel.padding * 2 : 0

    panelWidth:  Theme.sidePanel.width
    panelHeight: Math.round(Math.min(side._screenHeight * Theme.sidePanel.heightFraction,
        Math.max(Theme.sidePanel.minHeight, side._fit)))

    panelColor:        Theme.sidePanel.background
    topLeftRadius:     Theme.sidePanel.radius
    topRightRadius:    Theme.sidePanel.radius
    bottomLeftRadius:  Theme.sidePanel.radius
    bottomRightRadius: Theme.sidePanel.radius
    contentMargin:     Theme.sidePanel.padding

    dimOpacity: Theme.sidePanel.dimOpacity
    dimColor:   Theme.sidePanel.dimColor

    shadowEnabled: Theme.sidePanel.shadowEnabled
    shadowRadius:  Theme.sidePanel.shadowRadius
    shadowColor:   Theme.sidePanel.shadowColor
    shadowOffsetX: Theme.sidePanel.shadowOffsetX
    shadowOffsetY: Theme.sidePanel.shadowOffsetY
}
