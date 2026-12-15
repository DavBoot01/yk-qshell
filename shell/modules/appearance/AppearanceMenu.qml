pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick

import qs.containers

// AppearanceMenu — how the shell lays out what it shows (AppearancePanel, over Appearance): a section of the
// settings, opened from them and with `qs ipc call settings open appearance`.
CenterMenu {
    id: root

    contentId: "appearance"
    section: "appearance"
    sectionTitle: "Appearance"
    sectionGlyph: "󰏘"
    sectionGroup: "appearance"
    sectionAbout: "How the shell lays out what it shows."

    content: Component { AppearancePanel {} }
}
