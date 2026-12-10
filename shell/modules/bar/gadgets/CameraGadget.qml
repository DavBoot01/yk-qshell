pragma ComponentBehavior: Bound

import QtQuick

import qs.themes
import qs.services
import qs.containers
import qs.modules.camera

// CameraGadget — the cameras in the middle of the screen: the picture, which camera and how, its
// controls; a right click, the bubble: a still, a recording. Lit while the camera is on; red,
// with its time, while a recording is made; the countdown before one
BarChip {
    id: cameraChip
    panelId:        "center-overlay"
    panelContentId: "camera"
    panelContent:   CameraMenu.content
    takesRightClick: true
    onRightClicked:  CameraBubble.open(cameraChip)
    Component.onCompleted:   CameraBubble.register(cameraChip)
    Component.onDestruction: CameraBubble.unregister(cameraChip)
    content: Component {
        GlyphLabel {
            glyph: CameraService.recordingNow ? "󰑊" : "󰄀"
            glyphColor: CameraService.recordingNow ? Theme.widget.colorCritical
                : CameraService.live ? Theme.colors.primary : Theme.widget.textColor
            // The countdown before a recording, then its time.
            text: CameraService.countdown > 0 ? CameraService.countdown
                : CameraService.recordingNow ? CameraBubble.clock(CameraService.recordSeconds) : ""
            textColor: CameraService.countdown > 0 ? Theme.colors.primary : Theme.widget.colorCritical
            bold: true
        }
    }
}
