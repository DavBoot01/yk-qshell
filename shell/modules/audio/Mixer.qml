pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick

import qs.containers

// Mixer — the audio mixer, in CenterOverlay ("center-overlay", contentId "mixer"): opened from the audio
// page of the right panel, or with `qs ipc call mixer toggle`.
CenterMenu {
    id: root

    contentId: "mixer"
    content: Component { MixerPanel {} }

    // The view shown: "playback" | "recording" | "outputs" | "inputs" | "cards"; kept between openings.
    view: "playback"
}
