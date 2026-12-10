pragma ComponentBehavior: Bound

import QtQuick

import qs.services
import qs.containers

// ClipboardGadget — the history in the middle of the screen; struck through while paused
BarChip {
    menu: ClipboardMenu
    content: Component {
        ClipboardWidget {
            available: ClipboardService.available
            paused:    ClipboardService.paused
        }
    }
}
