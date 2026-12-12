pragma ComponentBehavior: Bound

import QtQuick

import qs.themes
import qs.services
import qs.containers
import qs.modules.audio
import qs.modules.network
import qs.modules.bluetooth
import qs.modules.clock
import qs.modules.power
import qs.modules.control

// SidePanelRight — the panel below the bar's right side: its pages audio, Wi-Fi, Bluetooth, the clock,
// power and the control centre, each a module's (PageStack), opened by the right chips and keys with
// PanelManager.togglePage(page). The control centre opens the others, with a way back named by `title`.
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

    // Its pages, registered with PanelManager: a chip or a key names the page, and this panel opens.
    readonly property var pages: [
        { id: "audio",     component: side._audio,     title: "Sound" },
        { id: "wifi",      component: side._wifi,      title: "Wi-Fi" },
        { id: "bluetooth", component: side._bluetooth, title: "Bluetooth" },
        { id: "clock",     component: side._clock,     title: "Clock" },
        { id: "power",     component: side._power,     title: "Power" },
        { id: "control",   component: side._control,   title: "Control centre" }
    ]
    Component.onCompleted: PanelManager.registerPages(side.panelId, side.pages.map(p => p.id))

    content: Component {
        PageStack {
            panelId: "side-right"
            pages: side.pages
        }
    }
    property Component _audio:     Component { AudioPanel {} }
    property Component _wifi:      Component { WiFiPanel {} }
    property Component _bluetooth: Component { BluetoothPanel {} }
    property Component _clock:     Component { ClockPage {} }
    property Component _power:     Component { PowerPanel {} }
    property Component _control:   Component { ControlCentre {} }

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
