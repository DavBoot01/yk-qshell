import QtQuick

// Typed theme group — see ThemeBase for how groups compose.
// A theme's "set" gives any value here by its path, e.g. `"sidePanel.width": 480`.
//
// The panel below the bar's right side (SidePanelRight): a window of its own, below the bar by `gap` and
// off the screen's side by `margin`, `width` wide; its height fits its page.
QtObject {
    // Fill — from the palette (ThemeBase)
    property color background
    property real  width:   460
    property real  radius:  20
    property real  padding: 16
    property real  gap:     8
    property real  margin:  12
    // Its height fits the page it shows, no less than `minHeight` and no more than `heightFraction` of the
    // screen's; past that the page scrolls.
    property real minHeight:      220
    property real heightFraction: 0.70
    // Dim overlay covering the screen behind the panel, below the bar
    property real  dimOpacity:    0.40
    property color dimColor
    // Drop shadow
    property bool  shadowEnabled: false
    property real  shadowRadius:  20
    property color shadowColor:   Qt.rgba(0, 0, 0, 0.60)
    property real  shadowOffsetX: 0
    property real  shadowOffsetY: 6
}
