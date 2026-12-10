import QtQuick

// Typed theme group — see ThemeBase for how groups compose.
// A theme's "set" gives any value here by its path, e.g. `"bar.pill.filled": true`.
//
// A pill holds a zone's gadgets inside its tab: a layout first, with no chrome of its own unless `filled`.
QtObject {
    // ── Look ──────────────────────────────────────────────────────────
    // false: no fill, no border, the gadgets only; true: `background` with a `borderColor` border.
    property bool  filled:      false
    property color background
    property color borderColor
    property real  borderWidth: 1
    property real  radius:      14

    // ── Sizing ────────────────────────────────────────────────────────
    property real minWidth: 80
    // Hold the widest width a pill's content has reached, so the bar does not breathe with every changing
    // number. It gives the room back only after the content has stayed narrower for holdRelease ms (a
    // gadget gone for good).
    property bool holdWidth:   true
    property int  holdRelease: 30000
    property real verticalMargin: 8
    property real horizontalPadding: 14

    // ── Width animation ───────────────────────────────────────────────
    property int widthAnimationDuration: 200
    property var widthAnimationEasing:   Easing.OutCubic
}
