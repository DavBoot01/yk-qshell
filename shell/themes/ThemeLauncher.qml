import QtQuick

// Typed theme group — see ThemeBase for how groups compose.
// Override single values from a theme with grouped syntax, e.g. `launcher.columns: 5`.
//
// The application launcher: a panel in the middle of the screen (CenterOverlay),
// a search field over a grid of the session's applications; and the favourites
// panel, in the same place, with the applications pinned and the most used.
QtObject {
    // ── Panel ─────────────────────────────────────────────────────────────────
    property color background:   Qt.rgba(0.09, 0.09, 0.14, 0.95)
    property real  radius:       24
    property real  padding:      20
    // A share of the screen, within these bounds.
    property real  widthFraction:  0.46
    property real  minWidth:       560
    property real  maxWidth:       880
    property real  heightFraction: 0.62
    property real  minHeight:      420
    property real  maxHeight:      720
    // Dim layer behind the panel (0 = none).
    property real  dimOpacity:   0.35
    property color dimColor:     "#000000"
    // Opening: the panel fades in and grows from this scale to 1.
    property real  scaleFrom:    0.94

    property bool  shadowEnabled: false
    property real  shadowRadius:  24
    property color shadowColor:   Qt.rgba(0, 0, 0, 0.60)
    property real  shadowOffsetX: 0
    property real  shadowOffsetY: 6

    // ── Search field ──────────────────────────────────────────────────────────
    property real  searchHeight:     44
    property color searchBackground: Qt.rgba(1, 1, 1, 0.06)

    // ── Grid ──────────────────────────────────────────────────────────────────
    property int   columns:    6
    property real  cellHeight: 112
    property real  iconSize:   48
    // The pin on a pinned application's icon.
    property real  pinSize:    18

    // ── Favourites ────────────────────────────────────────────────────────────
    // The favourites panel (FavoritesPanel): at most columns × rows
    // applications, each cell this wide; the panel is as large as they are.
    property int   favoritesColumns:   6
    property int   favoritesRows:      2
    property real  favoritesCellWidth: 112
}
