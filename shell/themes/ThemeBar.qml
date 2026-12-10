import QtQuick

// Typed theme group — see ThemeBase for how groups compose.
// Override single values from a theme with grouped syntax, e.g. `bar.background: "#fff"`.
//
// The bar is three tabs hanging from the screen's edge, one behind each pill (left, centre, right), each
// flaring into the edge with concave corners; between them the screen shows through. The space of the bar
// is reserved all the same. A panel grown from a tab (centerDropdown.morph, sidePanel.morph) takes the
// tab's fill and outline.
QtObject {
    // ── Tabs ──────────────────────────────────────────────────────────────
    // Their fill; the panels grown from them take it too.
    property color background: Qt.rgba(0.12, 0.12, 0.18, 0.85)
    // Convex radius of a tab's two free corners.
    property real  tabRadius:     14
    // Radius of the concave corners where a tab meets the edge.
    property real  tabFlare:      14
    // Extra room between a pill and its tab, on each side.
    property real  tabPadding:    0
    // true: the left and right tabs run into the screen's corners (no flare there).
    // false: they stand off the corners and flare on both sides, like the centre.
    property bool  tabFlushEdges: false
    // When not flush: gap between the screen's side and where a side tab's flare starts.
    property real  tabEdgeMargin: 16
    // When flush: gap between the screen's side and a side pill.
    property real  horizontalMargin: 14

    // ── Gadgets ───────────────────────────────────────────────────────────
    // Spacing between the gadgets in a pill.
    property real itemSpacing: 10

    // ── Pill ──────────────────────────────────────────────────────────────
    // The container of a zone's gadgets, inside its tab.
    property ThemeBarPill pill: ThemeBarPill {}
    // ── Chip ──────────────────────────────────────────────────────────────
    // The wrapper of one gadget inside a pill.
    property ThemeBarChip chip: ThemeBarChip {}
    // ── Auto-hide ─────────────────────────────────────────────────────────
    // When enabled, the bar slides off the edge when idle and comes back on hover or on Super held.
    property ThemeBarAutoHide autoHide: ThemeBarAutoHide {}
}
