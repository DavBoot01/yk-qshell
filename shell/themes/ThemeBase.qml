import QtQuick

// ThemeBase — a theme: its palette, and the typed groups every component reads (Theme.bar.pill.radius,
// Theme.widget.textColor…), their colours derived from the palette here.
//
// A theme is not written in QML: it is a JSON file (see Theme), from which Theme builds a ThemeBase,
// sets the palette's roles and then every value its "set" names, by path:
//
//   { "palette": { "primary": "#8839ef" }, "set": { "bar.chip.filled": true } }
//
// So a colour follows the palette unless the theme gives that very value.
QtObject {
    id: theme

    // ── Palette ───────────────────────────────────────────────────────────────
    property ThemePalette palette: ThemePalette {}
    // A colour of the palette at the opacity given.
    function tint(c: color, a: real): color { return Qt.rgba(c.r, c.g, c.b, a) }

    // ── Colors ────────────────────────────────────────────────────────────────
    property ThemeColors colors: ThemeColors {
        background: theme.palette.base
        surface:    theme.palette.surface
        primary:    theme.palette.primary
        outline:    theme.palette.outline
    }
    // ── Corner radii ──────────────────────────────────────────────────────────
    property ThemeRounding rounding: ThemeRounding {}
    // ── Bar ───────────────────────────────────────────────────────────────────
    property ThemeBar bar: ThemeBar {
        background: theme.tint(theme.palette.base, theme.palette.barOpacity)
        pill.background:  theme.tint(theme.palette.base, 0.70)
        pill.borderColor: theme.palette.primary
        chip.background:  theme.tint(theme.palette.base, 0.80)
        chip.borderColor: theme.palette.primary
    }
    // ── Center dropdown ───────────────────────────────────────────────────────
    // Overlay panel that slides below the center pill.
    property ThemeCenterDropdown centerDropdown: ThemeCenterDropdown {
        background: theme.tint(theme.palette.base, theme.palette.panelOpacity)
    }
    // ── Side panel ────────────────────────────────────────────────────────────
    // Right (and future left) slide-in panel.
    property ThemeSidePanel sidePanel: ThemeSidePanel {
        background: theme.tint(theme.palette.base, theme.palette.panelOpacity)
        dimColor:   theme.palette.shade
    }
    // ── Speech bubble ─────────────────────────────────────────────────────────
    // A small panel whose tip points at what it edits (BubblePanel).
    property ThemeBubble bubble: ThemeBubble {
        background: theme.tint(theme.palette.base, theme.palette.panelOpacity)
    }
    // ── Launcher ──────────────────────────────────────────────────────────────
    // The application launcher, a panel in the middle of the screen.
    property ThemeLauncher launcher: ThemeLauncher {
        background:       theme.tint(theme.palette.base, theme.palette.panelOpacity)
        dimColor:         theme.palette.shade
        searchBackground: theme.tint(theme.palette.text, 0.06)
    }
    // ── Surface relief ────────────────────────────────────────────────────────
    // Rim and sheen of the bar's tabs and the panels (flat by default).
    property ThemeSurface surface: ThemeSurface {}
    // ── Glass ─────────────────────────────────────────────────────────────────
    // Glass surfaces: GlassPanel, Well, Chip (off unless a theme turns it on).
    property ThemeGlass glass: ThemeGlass {}
    // ── Layout sizes ──────────────────────────────────────────────────────────
    property ThemeSizes sizes: ThemeSizes {}
    // ── Animation ─────────────────────────────────────────────────────────────
    property ThemeAnimation animation: ThemeAnimation {}
    // ── Widget content ────────────────────────────────────────────────────────
    // What is drawn inside the bar's chips and the panels: text, fills, state colours.
    property ThemeWidget widget: ThemeWidget {
        textColor:        theme.palette.text
        textColorDim:     theme.palette.textDim
        iconColor:        theme.palette.text
        subtleBackground: theme.tint(theme.palette.text, 0.04)
        hoverBackground:  theme.tint(theme.palette.text, 0.06)
        activeBackground: theme.palette.selection
        colorOk:          theme.palette.ok
        colorWarn:        theme.palette.warn
        colorCritical:    theme.palette.critical
    }
}
