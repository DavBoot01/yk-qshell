import QtQuick

// Typed theme group — see ThemeBase for how groups compose.
// Override single values from a theme with grouped syntax, e.g. `bubble.radius: 8`.
//
// The speech bubble (BubblePanel): a small panel that comes out of the thing
// it edits, its tip pointing at it. It wears the surface relief
// (Theme.surface) like the other panels.
QtObject {
    // Fill — mirrors the panels'
    property color background: Qt.rgba(0.12, 0.12, 0.18, 0.92)
    property real  radius:     12
    // Room between the bubble's edge and its content
    property real  padding:    12
    // The tip: its base along the body and its length out of it
    property real  tipWidth:   18
    property real  tipHeight:  9
    // Room between the tip and the thing it points at
    property real  gap:        4
    // Least room between the body and the screen's sides
    property real  screenMargin: 8
    // Opening: it grows out of its tip, from this scale, by this far
    property real  fromScale:  0.86
    property real  rise:       10
    property int   openDuration:  300
    property int   closeDuration: 180
}
