pragma ComponentBehavior: Bound

import QtQuick

import qs.widgets
import qs.services
import qs.containers
import qs.modules.clipboard

// ClipboardGadget — the history in the middle of the screen; struck through while paused
BarChip {
    panelId:        "center-overlay"
    panelContentId: "clipboard"
    panelContent:   ClipboardMenu.content
    content: Component {
        ClipboardWidget {
            available: ClipboardService.available
            paused:    ClipboardService.paused
        }
    }
}
