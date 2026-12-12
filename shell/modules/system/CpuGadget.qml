pragma ComponentBehavior: Bound

import QtQuick

import qs.themes
import qs.services
import qs.containers

// CpuGadget — the processor's load; a click opens the centre panel on its "system" page. As glass has it
// (Theme.glass), its usage with a line of its last half minute.
BarChip {
    id: chip
    page: "system"
    content: Theme.glass.enabled ? chip._sparkline : chip._classic

    // A reading came: the line is drawn again.
    property int _revision: 0
    Connections {
        target: SystemStats
        function onSampled(): void { chip._revision++ }
    }

    property Component _classic: Component {
        CpuWidget {
            opacity: SystemStats.stale ? 0.4 : 1
            totalPercent: SystemStats.cpuTotal
            corePercents: SystemStats.cpuCores
        }
    }
    property Component _sparkline: Component {
        CpuSparkline {
            opacity: SystemStats.stale ? 0.4 : 1
            totalPercent: SystemStats.cpuTotal
            history: SystemStats.cpuHistory
            revision: chip._revision
        }
    }
}
