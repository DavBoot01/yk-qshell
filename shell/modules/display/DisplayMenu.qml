pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick

import qs.containers

// DisplayMenu — the monitors, the night light, idleness and the keyboard, in CenterOverlay ("center-overlay",
// contentId "display"): opened from the power page, the system page, or `qs ipc call display open [view]`.
CenterMenu {
    id: root

    contentId: "display"

    section: "display"

    sectionTitle: "Display"

    sectionGlyph: "󰍹"

    sectionGroup: "devices"

    sectionAbout: "The monitors, the night light, when the screen goes idle, and the keyboard."
    content: Component { DisplayPanel {} }

    // "monitors" | "night" | "idle" | "keyboard"
    view: "monitors"
}
