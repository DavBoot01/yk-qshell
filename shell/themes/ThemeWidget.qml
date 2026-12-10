import QtQuick

// Typed theme group — see ThemeBase for how groups compose: the colours come from the palette, the rest
// from here; a theme's "set" can give any of them, e.g. `"widget.fontSize": 13`.
QtObject {
    // Primary text — main values (time, labels, titles)
    property color textColor
    // Muted text — secondary values (seconds, date, captions)
    property color textColorDim
    // SVG icon tint — applied when LauncherButton.iconColor is active
    property color iconColor
    // Interaction fills — translucent overlays that work on any panel colour.
    // subtleBackground: resting fill of list rows / cards
    // hoverBackground:  pointer over an interactive item
    // activeBackground: selected tab / open-panel chip / pressed row
    property color subtleBackground
    property color hoverBackground
    property color activeBackground
    // Healthy, high (> 70 %), critical (> 90 %, failed)
    property color colorOk
    property color colorWarn
    property color colorCritical
    // Nerd Font required for icon glyphs in bar context
    property string fontFamily:    "JetBrainsMono Nerd Font"
    property int    fontSize:      14
    property int    fontSizeSmall: 12
    property int    fontSizeLarge: 16
}
