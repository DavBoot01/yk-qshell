pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick

import qs.containers
import qs.services

// Mixer — the audio mixer, in CenterOverlay ("center-overlay", contentId "mixer"): opened from the audio
// page of the right panel, or with `qs ipc call mixer toggle`.
CenterMenu {
    id: root

    // The service flows while the manager is shown.
    Binding {
        target: AudioService
        property: "mixerShown"
        value: true
        when: root.opened
        restoreMode: Binding.RestoreBindingOrValue
    }

    contentId: "mixer"

    section: "sound"

    sectionTitle: "Sound"

    sectionGlyph: "󰕾"

    sectionGroup: "devices"

    sectionAbout: "What plays and what records, and through which devices."
    content: Component { MixerPanel {} }

    // The view shown: "playback" | "recording" | "outputs" | "inputs" | "cards"; kept between openings.
    view: "playback"
}
