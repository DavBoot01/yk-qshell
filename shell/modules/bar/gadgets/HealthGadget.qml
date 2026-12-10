pragma ComponentBehavior: Bound

import QtQuick

import qs.themes
import qs.services
import qs.containers
import qs.modules.health

// HealthGadget — shown while a unit has failed: a warning and how many; a click opens the services
BarChip {
    panelId:        "center-overlay"
    panelContentId: "health"
    panelContent:   HealthMenu.content
    content: Component {
        GlyphLabel {
            glyph: "󰀦"
            glyphColor: Theme.widget.colorWarn
            text: HealthService.failed.length
            textColor: Theme.widget.colorWarn
        }
    }
}
