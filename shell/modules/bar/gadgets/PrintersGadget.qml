pragma ComponentBehavior: Bound

import QtQuick

import qs.themes
import qs.services
import qs.containers
import qs.modules.printers

// PrintersGadget — shown while a job is in the queue or a printer needs a hand; a click opens them
BarChip {
    panelId:        "center-overlay"
    panelContentId: "printers"
    panelContent:   PrintersMenu.content
    content: Component {
        GlyphLabel {
            glyph: "󰐪"
            glyphColor: PrintersService.troubled > 0 ? Theme.widget.colorCritical : Theme.widget.textColor
            text: PrintersService.jobs.length > 0 ? PrintersService.jobs.length : ""
        }
    }
}
