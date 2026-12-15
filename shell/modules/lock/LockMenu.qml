pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick

import qs.containers

// LockMenu — how the lock screen looks (LockSettingsPanel, over LockSettings): a section of the settings,
// opened from them and with `qs ipc call settings open lock`.
CenterMenu {
    id: root

    contentId: "lock"
    section: "lock"
    sectionTitle: "Lock screen"
    sectionGlyph: "󰌾"
    sectionGroup: "appearance"
    sectionAbout: "The picture behind the lock screen."

    content: Component { LockSettingsPanel {} }
}
