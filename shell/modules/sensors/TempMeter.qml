pragma ComponentBehavior: Bound

import QtQuick

import qs.themes
import qs.widgets

// TempMeter — the CPU's temperature in a line of the bar, as glass has it (Theme.glass): a thermometer and
// the degrees in the temperature's colour (Theme.glass.heat), and a short bar of how near it is to its
// limit (the sensor's critical or high one, else 100 °C).
//
// Bind from Sensors:
//   celsius: Sensors.cpuCelsius
//   limit:   Sensors.cpu?.critical || Sensors.cpu?.high || 100
//   level:   Sensors.level
Row {
    id: root

    property int    celsius: -1
    property real   limit:   100
    property string level:   "normal"

    spacing: 8

    readonly property color _ink: Theme.glass.heat(root.celsius, Theme.colors.primary,
                                                   Theme.widget.colorCritical, root.level)

    Text {
        anchors.verticalCenter: parent.verticalCenter
        text: "󰔏"
        color: root._ink
        font.family: Theme.glass.mono
        font.pixelSize: 15
        Behavior on color { ColorAnimation { duration: Theme.animation.duration } }
    }
    // A reading's text as wide as its widest, so the island keeps its width as the reading moves (the
    // islands beside it would give way and come back otherwise).
    TextMetrics {
        id: widest
        font.family: Theme.glass.mono
        font.pixelSize: Theme.widget.fontSize
        font.bold: true
        text: "100°"
    }
    Text {
        anchors.verticalCenter: parent.verticalCenter
        width: widest.advanceWidth
        text: root.celsius < 0 ? "—" : root.celsius + "°"
        color: Theme.widget.textColor
        font.family: Theme.glass.mono
        font.pixelSize: Theme.widget.fontSize
        font.bold: true
    }
    // How near its limit: the meter's gradient on to its hot colour, plain critical where the sensor says so.
    GlowBar {
        anchors.verticalCenter: parent.verticalCenter
        width: 44
        height: 5
        // Read every second: drawn at once, not animated a frame at a time.
        animated: false
        value: root.celsius / root.limit
        readonly property bool critical: root.level === "critical"
        from: critical ? Theme.widget.colorCritical : Theme.glass.meterFrom
        to: critical ? Theme.widget.colorCritical : Theme.glass.meterTo
        hot: critical ? "transparent" : Theme.glass.meterHot
    }
}
