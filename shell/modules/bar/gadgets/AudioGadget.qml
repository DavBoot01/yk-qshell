pragma ComponentBehavior: Bound

import QtQuick

import qs.services
import qs.containers
import qs.modules.bar
import qs.modules.audio

// AudioGadget — the volume, the microphone, who records; a click toggles the right panel on its audio page
BarChip {
    panelId:        "side-right"
    panelContentId: "audio"
    panelContent:   BarPanels.rightPanel
    content: Component {
        AudioWidget {
            volume:     AudioService.volume
            muted:      AudioService.muted
            outputForm: AudioService.outputForm
            hasInput:   AudioService.hasInput
            inputMuted: AudioService.inputMuted
            recording:  AudioService.recordingApps.length > 0
            level:      AudioService.outputLevel
            onStepped:  steps => AudioService.stepVolume(steps)
            onMuteToggled: AudioService.toggleMute()
        }
    }
}
