pragma ComponentBehavior: Bound

import QtQuick

import qs.themes

// CenterDropdown — the panel below the bar's centre: the carousel of the system, the sensors and the network
// (CenterCarousel), opened by the centre chips with PanelManager.toggle("center-dropdown", page, …).
// A window of its own (OverlayPanel): its size is a share of the screen's, whatever the bar's.
OverlayPanel {
    id: dropdown

    panelId:   "center-dropdown"
    placement: "top"
    align:     "center"
    topInset:  Theme.sizes.barHeight + Theme.centerDropdown.gap

    readonly property real _screenWidth:  dropdown.screen ? dropdown.screen.width  : 1280
    readonly property real _screenHeight: dropdown.screen ? dropdown.screen.height : 800
    panelWidth: Math.round(Math.max(Theme.centerDropdown.minWidth,
        Math.min(Theme.centerDropdown.maxWidth, dropdown._screenWidth * Theme.centerDropdown.widthFraction)))
    panelHeight: Math.round(Math.min(dropdown._screenHeight * Theme.centerDropdown.heightFraction,
        Theme.centerDropdown.maxHeight))

    panelColor:        Theme.centerDropdown.background
    topLeftRadius:     Theme.centerDropdown.radius
    topRightRadius:    Theme.centerDropdown.radius
    bottomLeftRadius:  Theme.centerDropdown.radius
    bottomRightRadius: Theme.centerDropdown.radius
    contentMargin:     Theme.centerDropdown.padding

    shadowEnabled: Theme.centerDropdown.shadowEnabled
    shadowRadius:  Theme.centerDropdown.shadowRadius
    shadowColor:   Theme.centerDropdown.shadowColor
    shadowOffsetX: Theme.centerDropdown.shadowOffsetX
    shadowOffsetY: Theme.centerDropdown.shadowOffsetY
}
