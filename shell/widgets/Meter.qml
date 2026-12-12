import QtQuick

import qs.themes

// Meter — a share as a thin bar: `value` from 0 to 1, coloured warn past `warn` and critical past
// `critical`, unless `ink` says otherwise. As glass has it (Theme.glass), a GlowBar: the meter's gradient
// and glow below `warn`, the warning's colour past it.
Rectangle {
    id: root

    property real value: 0
    property real warn: 0.8
    property real critical: 0.92
    property color ink: root.value >= root.critical ? Theme.widget.colorCritical
        : root.value >= root.warn ? Theme.widget.colorWarn : Theme.colors.primary

    readonly property bool _glass: Theme.glass.enabled
    readonly property bool _alarm: root.value >= root.warn

    implicitHeight: 6
    radius: height / 2
    color: root._glass ? "transparent" : Theme.colors.outline

    GlowBar {
        visible: root._glass
        anchors.fill: parent
        value: root.value
        from: root._alarm ? root.ink : Theme.glass.meterFrom
        to: root._alarm ? root.ink : Theme.glass.meterTo
    }

    Rectangle {
        visible: !root._glass
        width: Math.max(root.value > 0 ? root.height : 0, root.width * Math.min(1, Math.max(0, root.value)))
        height: root.height
        radius: root.radius
        color: root.ink
        Behavior on width { NumberAnimation { duration: Theme.animation.duration } }
        Behavior on color { ColorAnimation { duration: Theme.animation.duration } }
    }
}
