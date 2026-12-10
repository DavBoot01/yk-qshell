pragma ComponentBehavior: Bound

import QtQuick

import qs.services
import qs.containers
import qs.modules.bar
import qs.modules.display

// BrightnessGadget — the screen's light; the wheel steps it, a click opens the power page
BarChip {
    panelId:        "side-right"
    panelContentId: "power"
    panelContent:   BarPanels.rightPanel
    content: Component {
        BrightnessWidget {
            available: Brightness.available
            percent:   Brightness.percent
            onStepped: steps => Brightness.step(steps)
        }
    }
}
