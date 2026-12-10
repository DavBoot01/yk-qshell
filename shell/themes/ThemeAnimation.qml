import QtQuick

// Typed theme group — see ThemeBase for how groups compose.
// A theme's "set" gives any value here by its path, e.g. `"animation.duration": 250`.
QtObject {
    // Standard transition duration in milliseconds
    property int duration: 200
    property var curve: Easing.OutCubic
    // Slower transition for larger, more elaborate motions
    property int durationLong: 350
    property var curveLong: Easing.OutExpo
}
