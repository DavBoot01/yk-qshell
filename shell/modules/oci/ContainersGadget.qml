pragma ComponentBehavior: Bound

import QtQuick

import qs.widgets
import qs.services
import qs.containers

// ContainersGadget — shown while one runs: the glyph and how many; a click opens them
BarChip {
    menu: ContainersMenu
    content: Component {
        GlyphLabel {
            glyph: "󰡨"
            text: ContainersService.running
        }
    }
}
