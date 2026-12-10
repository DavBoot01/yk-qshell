pragma ComponentBehavior: Bound

import QtQuick

import qs.widgets
import qs.containers

// ScratchpadsGadget — Scratchpads of the current desktop (hyprland-vdm 0.10): hidden when none is declared
BarChip {
    content: Component {
        ScratchpadIndicator {}
    }
}
