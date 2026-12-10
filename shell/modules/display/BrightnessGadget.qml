pragma ComponentBehavior: Bound

import QtQuick

import qs.services
import qs.containers

// BrightnessGadget — the screen's light; the wheel steps it, a click opens the power page
BarChip {
    panelId:        "side-right"
    panelContentId: "power"
    content: Component {
        BrightnessWidget {
            available: Brightness.available
            percent:   Brightness.percent
            onStepped: steps => Brightness.step(steps)
        }
    }
}
