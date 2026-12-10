pragma ComponentBehavior: Bound

import QtQuick

import qs.services
import qs.containers

// RamGadget — the memory in use; a click opens the "system" page too (both chips light up together)
BarChip {
    panelId:        "center-dropdown"
    panelContentId: "system"
    content: Component {
        RamWidget {
            opacity: SystemStats.stale ? 0.4 : 1
            usedPercent: SystemStats.ramUsedPercent
            usedMiB:     SystemStats.ramUsedMiB
            totalMiB:    SystemStats.ramTotalMiB
        }
    }
}
