import QtQuick

// Typed theme group — see ThemeBase for how groups compose.
// A theme's "set" gives any value here by its path, e.g. `"centerDropdown.radius": 12`.
//
// The panel below the bar's centre (CenterDropdown): a window of its own, below the bar by `gap`.
QtObject {
    // Fill — from the palette (ThemeBase)
    property color background
    property real  radius:  20
    property real  padding: 16
    // Room between the bar and the panel.
    property real  gap:     8
    // Its width: a share of the screen's, within these bounds; its height a share, up to maxHeight.
    property real widthFraction:  0.40
    property real minWidth:       560
    property real maxWidth:       900
    property real heightFraction: 0.25
    property real maxHeight:      400
    // Shadow
    property bool  shadowEnabled: false
    property real  shadowRadius:  12
    property color shadowColor:   Qt.rgba(0, 0, 0, 0.50)
    property real  shadowOffsetX: 0
    property real  shadowOffsetY: 4
}
