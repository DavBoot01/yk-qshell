pragma ComponentBehavior: Bound

import QtQuick

import qs.themes
import qs.services
import qs.containers
import qs.modules.updates

// UpdatesGadget — shown while something waits, or a new kernel wants a reboot; a click opens them
BarChip {
    panelId:        "center-overlay"
    panelContentId: "updates"
    panelContent:   UpdatesMenu.content
    content: Component {
        GlyphLabel {
            glyph: UpdatesService.reboot ? "󰜉" : "󰚰"
            glyphColor: UpdatesService.reboot ? Theme.widget.colorWarn : Theme.widget.textColor
            text: UpdatesService.count > 0 ? UpdatesService.count : ""
        }
    }
}
