pragma ComponentBehavior: Bound

import QtQuick

import qs.themes
import qs.services
import qs.containers
import qs.modules.screen

// ScreenGadget — a click, the bubble: a still, a recording; a right click, a still of an area at once.
// Red, with its time, while a recording is made, and a click stops it; the countdown before one
BarChip {
    id: screenChip
    takesClick:  true
    takesRightClick: true
    onClicked: {
        if (ScreenService.recordingNow || ScreenService.countdown > 0)
            ScreenService.stopRecording()
        else
            ScreenBubble.open(screenChip)
    }
    onRightClicked: {
        ScreenService.setOption("target", "area")
        ScreenService.shot("")
    }
    Component.onCompleted:   ScreenBubble.register(screenChip)
    Component.onDestruction: ScreenBubble.unregister(screenChip)
    content: Component {
        GlyphLabel {
            glyph: ScreenService.recordingNow ? "󰑊" : "󰹑"
            glyphColor: ScreenService.recordingNow ? Theme.widget.colorCritical : Theme.widget.textColor
            // The countdown before a recording, then its time.
            text: ScreenService.countdown > 0 ? ScreenService.countdown
                : ScreenService.recordingNow ? ScreenBubble.clock(ScreenService.recordSeconds) : ""
            textColor: ScreenService.countdown > 0 ? Theme.colors.primary : Theme.widget.colorCritical
            bold: true
        }
    }
}
