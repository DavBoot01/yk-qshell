pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick

import qs.containers

// BarSettings — the bar's settings in the middle of the screen (contentId "bar"): which gadgets, where, and
// how (BarSettingsPanel, over BarConfig). Opened from the "…" bubble, a right click on the
// bar's empty strip, the launcher's actions, and `qs ipc call bar settings`.
CenterMenu {
    id: root

    contentId: "bar"

    section: "bar"

    sectionTitle: "Bar"

    sectionGlyph: "󰕮"

    sectionGroup: "appearance"

    sectionAbout: "Which gadgets the bar shows, where, and how they give way."
    content: Component { BarSettingsPanel {} }
}
