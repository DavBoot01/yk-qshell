pragma ComponentBehavior: Bound

import QtQuick

import qs.themes
import qs.services
import qs.containers
import qs.modules.system
import qs.modules.sensors
import qs.modules.network

// CenterDropdown — the panel below the bar's centre: the carousel (Carousel) of the system, the sensors and
// the network, each a module's page, opened by the centre chips and keys with PanelManager.togglePage(page).
// A window of its own (OverlayPanel): its size is a share of the screen's, whatever the bar's.
OverlayPanel {
    id: dropdown

    panelId:   "center-dropdown"
    placement: "top"
    align:     "center"
    topInset:  Theme.sizes.barHeight + Theme.centerDropdown.gap

    // Its pages, registered with PanelManager: a chip or a key names the page, and this panel opens.
    readonly property var pages: [
        { id: "system",  component: dropdown._system },
        { id: "sensors", component: dropdown._sensors },
        { id: "network", component: dropdown._network }
    ]
    Component.onCompleted: PanelManager.registerPages(dropdown.panelId, dropdown.pages.map(p => p.id))

    content: Component {
        Carousel {
            panelId: "center-dropdown"
            pages: dropdown.pages
        }
    }
    property Component _system:  Component { SystemPage {} }
    property Component _sensors: Component { SensorsPage {} }
    property Component _network: Component { NetworkPage {} }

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
