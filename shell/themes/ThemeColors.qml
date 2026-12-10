import QtQuick

// Typed theme group — its values come from the palette (ThemeBase); a theme's "set" can still give one.
QtObject {
    // Panel and window background
    property color background
    // Elevated surfaces: cards, a window's miniature
    property color surface
    // The accent
    property color primary
    // Borders and dividers
    property color outline
}
