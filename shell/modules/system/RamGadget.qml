pragma ComponentBehavior: Bound

import QtQuick

import qs.themes
import qs.services
import qs.containers

// RamGadget — the memory in use; a click opens the "system" page too (both chips light up together). As
// glass has it (Theme.glass), a ring of it.
BarChip {
    id: chip
    page: "system"
    content: Theme.glass.enabled ? chip._ring : chip._classic

    property Component _classic: Component {
        RamWidget {
            opacity: SystemStats.stale ? 0.4 : 1
            usedPercent: SystemStats.ramUsedPercent
            usedMiB:     SystemStats.ramUsedMiB
            totalMiB:    SystemStats.ramTotalMiB
        }
    }
    property Component _ring: Component {
        RamRing {
            opacity: SystemStats.stale ? 0.4 : 1
            usedPercent: SystemStats.ramUsedPercent
            usedMiB:     SystemStats.ramUsedMiB
            totalMiB:    SystemStats.ramTotalMiB
        }
    }
}
