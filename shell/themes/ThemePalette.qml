import QtQuick

// The palette — the roles a theme colours, from which ThemeBase derives every colour of the groups. A
// theme's JSON gives them in "palette" (the colours) and "opacity" (bar, panel); a role it leaves out keeps
// the value below, the "base" theme's.
QtObject {
    // The surfaces' colour: the bar's tabs and the panels, at their opacity.
    property color base:     "#000000"
    // Raised things on a surface: a card, a window's miniature.
    property color surface:  "#262626"
    property color text:     "#ffffff"
    // Secondary text: captions, seconds, what is off.
    property color textDim:  Qt.rgba(1, 1, 1, 0.70)
    // The accent: what is selected, focused, open.
    property color primary:  "#ffb870"
    // Tracks, separators, idle dots and bars.
    property color outline:  "#4d4d4d"
    // What dims the screen behind a panel.
    property color shade:    "#000000"
    property color ok:       "#a6e3a1"
    property color warn:     "#f9e2af"
    property color critical: "#f38ba8"
    // The fill of a selected tab, an open panel's chip, a pressed row: the text's colour, faint, unless a
    // theme gives one.
    property color selection: Qt.rgba(text.r, text.g, text.b, 0.10)

    // How opaque the bar's tabs are, and the panels (centre dropdown, side panel, bubble, launcher).
    property real barOpacity:   0.72
    property real panelOpacity: 0.72
}
