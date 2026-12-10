pragma ComponentBehavior: Bound

import QtQuick

import qs.services
import qs.containers
import qs.modules.bar
import qs.modules.system

// CpuGadget — the processor's load; a click opens the centre panel on its "system" page
BarChip {
    panelId:        "center-dropdown"
    panelContentId: "system"
    panelContent:   BarPanels.carousel
    content: Component {
        CpuWidget {
            opacity: SystemStats.stale ? 0.4 : 1
            totalPercent: SystemStats.cpuTotal
            corePercents: SystemStats.cpuCores
        }
    }
}
