pragma ComponentBehavior: Bound

import QtQuick

import qs.themes
import qs.services
import qs.containers

// SystemGadget — the processor's load and the memory in use, one chip for both; a click opens the centre
// panel on its "system" page. As glass has it (Theme.glass), the usage with a line of its last half minute
// (CpuSparkline) and a ring of the memory (RamRing); otherwise CpuWidget and RamWidget.
BarChip {
    id: chip
    page: "system"
    content: Theme.glass.enabled ? chip._glassFace : chip._classic

    // A reading came: the line is drawn again.
    property int _revision: 0
    Connections {
        target: SystemStats
        function onSampled(): void { chip._revision++ }
    }

    property Component _classic: Component {
        Row {
            opacity: SystemStats.stale ? 0.4 : 1
            spacing: Theme.bar.itemSpacing
            CpuWidget {
                anchors.verticalCenter: parent.verticalCenter
                totalPercent: SystemStats.cpuTotal
                corePercents: SystemStats.cpuCores
            }
            RamWidget {
                anchors.verticalCenter: parent.verticalCenter
                usedPercent: SystemStats.ramUsedPercent
                usedMiB:     SystemStats.ramUsedMiB
                totalMiB:    SystemStats.ramTotalMiB
            }
        }
    }
    property Component _glassFace: Component {
        Row {
            opacity: SystemStats.stale ? 0.4 : 1
            spacing: Theme.bar.itemSpacing + 4
            CpuSparkline {
                anchors.verticalCenter: parent.verticalCenter
                totalPercent: SystemStats.cpuTotal
                history: SystemStats.cpuHistory
                revision: chip._revision
            }
            RamRing {
                anchors.verticalCenter: parent.verticalCenter
                usedPercent: SystemStats.ramUsedPercent
                usedMiB:     SystemStats.ramUsedMiB
                totalMiB:    SystemStats.ramTotalMiB
            }
        }
    }
}
