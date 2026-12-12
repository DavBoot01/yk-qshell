import QtQuick

// Typed theme group — see ThemeBase for how groups compose.
// A theme's "set" gives any value here by its path, e.g. `"glass.enabled": true`.
//
// Glass: surfaces of tinted, domed glass over what the compositor blurs behind them — a gradient rim lit
// from the top left and cyan at the bottom right, a fill darkening downwards, a light line and a glow at
// the top, a shade at the bottom. Drawn by GlassPanel (an island, a popover), Well (a card inside one) and
// Chip (a small button, a workspace).
//
// Off by default: the surfaces keep their own look. The theme "glass" turns it on, and gives the palette
// its text and accent; the colours below are glass's own, not the palette's.
QtObject {
    // Whether the shell's surfaces are glass: the bar's islands (BarContainer), the panels (OverlayPanel),
    // the bubbles (BubblePanel), the toasts and the notifications.
    property bool enabled: false

    // ── Fill ──────────────────────────────────────────────────────────────────
    // Top to bottom: glassTop at 0, glassMid at 0.38, glassBottom at 1.
    property color glassTop:    Qt.rgba(58 / 255, 78 / 255, 150 / 255, 0.42)
    property color glassMid:    Qt.rgba(20 / 255, 30 / 255, 68 / 255, 0.55)
    property color glassBottom: Qt.rgba(10 / 255, 16 / 255, 40 / 255, 0.70)
    // A well (an inner card): wellTop at 0, wellBottom from 0.55.
    property color wellTop:     Qt.rgba(150 / 255, 180 / 255, 255 / 255, 0.07)
    property color wellBottom:  Qt.rgba(5 / 255, 10 / 255, 28 / 255, 0.45)

    // ── Edges ─────────────────────────────────────────────────────────────────
    // The rim, from the top (rimLight) through rimMid and rimFade to the bottom (rimCyan).
    property color rimLight:    Qt.rgba(1, 1, 1, 0.75)
    property color rimMid:      Qt.rgba(160 / 255, 190 / 255, 255 / 255, 0.22)
    property color rimFade:     Qt.rgba(140 / 255, 170 / 255, 255 / 255, 0.04)
    property color rimCyan:     Qt.rgba(90 / 255, 216 / 255, 255 / 255, 0.55)
    property color wellBorder:  Qt.rgba(160 / 255, 190 / 255, 255 / 255, 0.16)

    // ── Relief ────────────────────────────────────────────────────────────────
    // The line along the top inside, the glow that fades from it, the shade at the bottom, and how tall
    // the glow and the shade are.
    property color topLine:     Qt.rgba(1, 1, 1, 0.30)
    // The design's are inset shadows drawn smaller than the panel (spread −18, −20), so they reach about
    // half their colour and height: so here.
    property color topGlow:     Qt.rgba(190 / 255, 210 / 255, 1, 0.16)
    property color bottomShade: Qt.rgba(0, 0, 0, 0.40)
    property real  topGlowHeight:     16
    property real  bottomShadeHeight: 22

    // ── Text ──────────────────────────────────────────────────────────────────
    // Beside the palette's text and textDim: softer and more muted.
    property color textSoft:    "#c9d4ff"
    property color textMuted:   "#6f7ba8"

    // ── Accents ───────────────────────────────────────────────────────────────
    // Beside the palette's primary (the accent): glass's cyan, its light tint, what is hot, and
    // what is written on the accent.
    property color cyan:        "#5ad8ff"
    property color cyanSoft:    "#bfefff"
    property color hot:         "#ffb86b"
    property color onAccent:    "#0a0f24"

    // ── Chips and what is chosen ──────────────────────────────────────────────
    // A chip that holds something (a workspace, a group of the bar's gadgets): its fill and border; an
    // empty one's dashed border. What is chosen (the workspace in focus, a gadget whose panel is open, a
    // section shown): its fill, its border and its text.
    property color chipFill:     Qt.rgba(140 / 255, 170 / 255, 1, 0.06)
    property color chipBorder:   Qt.rgba(140 / 255, 170 / 255, 1, 0.18)
    property color chipDash:     Qt.rgba(140 / 255, 170 / 255, 1, 0.14)
    property color selectFill:   Qt.rgba(90 / 255, 216 / 255, 1, 0.08)
    property color selectBorder: Qt.rgba(90 / 255, 216 / 255, 1, 0.22)
    property color selectText:   "#bfefff"

    // ── Meters ────────────────────────────────────────────────────────────────
    // A bar, a ring, a gauge, a slider (GlowBar, GlowArc): its track, and its fill a gradient along the
    // whole track from meterFrom to meterTo — and on to meterHot for a temperature — with a glow of
    // meterGlow about it.
    property color meterTrack: Qt.rgba(1, 1, 1, 0.07)
    property color meterFrom:  "#5b8cff"
    property color meterTo:    "#9b7bff"
    property color meterHot:   "#ff8a3d"
    property color meterGlow:  Qt.rgba(110 / 255, 120 / 255, 1, 0.55)

    // ── Heat ──────────────────────────────────────────────────────────────────
    // A temperature's colour: cyan below heatWarm, the accent below heatHot, `hot` from there; the
    // critical colour where the sensor says it is critical.
    property real heatWarm: 50
    property real heatHot:  65
    function heat(celsius: real, accent: color, critical: color, level: string): color {
        return level === "critical" ? critical
             : celsius >= heatHot ? hot
             : celsius >= heatWarm ? accent
             : cyan
    }

    // ── Shapes ────────────────────────────────────────────────────────────────
    property real radiusPanel:  22   // large panels
    property real radiusIsland: 16   // the bar's islands
    property real radiusWell:   14   // inner cards
    property real radiusChip:   10   // chips, small buttons
    property real radiusGroup:  11   // a group of the bar's gadgets, a square button

    // A group of the bar's gadgets (BarZone): its height, and its room at either end.
    property real groupHeight:  36
    property real groupPadding: 10

    // ── Fonts ─────────────────────────────────────────────────────────────────
    // A font that is not installed falls back to the system's.
    property string sans: "Inter"
    property string mono: "JetBrainsMono Nerd Font"
}
