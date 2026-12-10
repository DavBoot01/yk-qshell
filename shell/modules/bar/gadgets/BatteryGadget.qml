pragma ComponentBehavior: Bound

import QtQuick

import qs.themes
import qs.services
import qs.containers
import qs.modules.bar
import qs.modules.power

// BatteryGadget — the charge, and the power profile where it is not the balanced one; a click opens the power
// page
BarChip {
    panelId:        "side-right"
    panelContentId: "power"
    panelContent:   BarPanels.rightPanel
    content: Component {
        Row {
            spacing: 4
            // The profile, where it is not the balanced one.
            Text {
                anchors.verticalCenter: parent.verticalCenter
                visible: Battery.profile === "power-saver" || Battery.profile === "performance"
                text: Battery.profile === "power-saver" ? "󰌪" : "󰓅"
                color: Battery.profile === "power-saver" ? Theme.colors.primary : Theme.widget.colorWarn
                font.family:    Theme.widget.fontFamily
                font.pixelSize: Theme.widget.fontSizeSmall
            }
            BatteryIndicator {
                anchors.verticalCenter: parent.verticalCenter
                present:     Battery.present
                percent:     Battery.percent
                charging:    Battery.charging
                full:        Battery.full
                powerNow:    Battery.powerNow
                timeToFull:  Battery.timeToFull
                timeToEmpty: Battery.timeToEmpty
            }
        }
    }
}
