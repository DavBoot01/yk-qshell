pragma ComponentBehavior: Bound

import QtQuick

import qs.themes
import qs.services
import qs.containers

// SensorsGadget — the CPU's temperature and every other one; a click opens the "sensors" page. As glass
// has it (Theme.glass), the CPU's temperature with a bar of how near it is to its limit.
BarChip {
    id: chip
    page: "sensors"
    content: Theme.glass.enabled ? chip._meter : chip._classic

    property Component _classic: Component {
        SensorsWidget {
            celsius:      Sensors.cpuCelsius
            level:        Sensors.level
            temperatures: Sensors.temperatures
        }
    }
    property Component _meter: Component {
        TempMeter {
            celsius: Sensors.cpuCelsius
            limit:   Sensors.cpu?.critical || Sensors.cpu?.high || 100
            level:   Sensors.level
        }
    }
}
