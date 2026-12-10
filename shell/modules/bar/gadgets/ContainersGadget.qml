pragma ComponentBehavior: Bound

import QtQuick

import qs.services
import qs.containers
import qs.modules.containers

// ContainersGadget — shown while one runs: the glyph and how many; a click opens them
BarChip {
    panelId:        "center-overlay"
    panelContentId: "containers"
    panelContent:   ContainersMenu.content
    content: Component {
        GlyphLabel {
            glyph: "󰡨"
            text: ContainersService.running
        }
    }
}
