pragma ComponentBehavior: Bound

import QtQuick

import qs.services
import qs.containers

// SensorsGadget — the CPU's temperature and every other one; a click opens the "sensors" page
BarChip {
    panelId:        "center-dropdown"
    panelContentId: "sensors"
    content: Component {
        SensorsWidget {
            celsius:      Sensors.cpuCelsius
            level:        Sensors.level
            temperatures: Sensors.temperatures
        }
    }
}
