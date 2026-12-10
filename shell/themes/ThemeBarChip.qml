import QtQuick

// Typed theme group — see ThemeBase for how groups compose.
// A theme's "set" gives any value here by its path, e.g. `"bar.chip.filled": true`.
//
// A chip wraps one gadget inside a pill: its click, its highlight while its panel is open, and, if
// `filled`, a background of its own.
QtObject {
    // ── Look ──────────────────────────────────────────────────────────
    // false: no fill, no border, the gadget only; true: `background` with a `borderColor` border.
    property bool  filled:      false
    property color background
    property color borderColor
    property real  borderWidth: 1
    // Smaller than the pill's: a rounded rectangle inside the capsule.
    property real  radius:      7

    // ── Sizing ────────────────────────────────────────────────────────
    // Horizontal padding between the gadget and the chip's edges.
    property real horizontalPadding: 6
}
