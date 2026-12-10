import QtQuick

// Typed theme group — see ThemeBase for how groups compose.
// A theme's "set" gives any value here by its path, e.g. `"sizes.barHeight": 40`.
QtObject {
    // Total bar area height reserved at the screen edge.
    // Must equal bar.pill.verticalMargin * 2 + (pill height desired).
    // The panels below the bar hang from it.
    property real barHeight: 44
}
