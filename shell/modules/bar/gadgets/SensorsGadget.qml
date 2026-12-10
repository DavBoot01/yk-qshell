pragma ComponentBehavior: Bound

import QtQuick

import qs.services
import qs.containers
import qs.modules.bar
import qs.modules.sensors

// SensorsGadget — the CPU's temperature and every other one; a click opens the "sensors" page
BarChip {
    panelId:        "center-dropdown"
    panelContentId: "sensors"
    panelContent:   BarPanels.carousel
    content: Component {
        SensorsWidget {
            celsius:      Sensors.cpuCelsius
            level:        Sensors.level
            temperatures: Sensors.temperatures
        }
    }
}
