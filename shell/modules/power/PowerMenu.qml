pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick

import qs.containers

// PowerMenu — the power's settings (PowerSettingsPanel): what happens while nobody touches the computer,
// keeping it awake, the battery's profile and limit. A section of the settings, opened from them, from the
// power page and with `qs ipc call settings open power`.
CenterMenu {
    id: root

    contentId: "power-settings"
    section: "power"
    sectionTitle: "Power"
    sectionGlyph: "󰂄"
    sectionGroup: "system"
    sectionAbout: "What happens while nobody touches the computer, keeping it awake, and the battery."

    content: Component { PowerSettingsPanel {} }
}
