pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Shapes

import qs.themes

// A ring that fills clockwise from the top: a fraction of a whole, with a value in its centre and a label
// below it.
//
//   CircularGauge { fraction: 0.66; color: …; value: "66°"; label: "k10temp Tctl" }
//
// As glass has it (Theme.glass): a card sunk into the glass (Well), the ring larger and open at the bottom
// (three quarters, from the lower left), the value in it, the label in bold, the sublabel in the
// monospace font; selected, the card is rimmed with the accent. Its arc is a GlowArc: the meter's gradient,
// on to its hot end where `hot` (a temperature), and its glow; a warning's `color` fills it plain.
Item {
    id: root

    property real fraction: 0        // [0–1], clamped
    property color color: Theme.colors.primary
    property string value: ""
    property string label: ""
    property string sublabel: ""
    property real size: 56
    property real thickness: 5
    property bool selected: false
    // Glass: the arc's gradient runs on to the meter's hot colour (a temperature).
    property bool hot: false

    signal clicked()

    readonly property bool _glass: Theme.glass.enabled
    readonly property real _size: root._glass ? 72 : root.size
    readonly property real _thickness: root._glass ? 6 : root.thickness
    // Glass: the card's padding above the ring and below the text.
    readonly property real _top: root._glass ? 14 : 0
    readonly property real _bottom: root._glass ? 12 : 0
    readonly property real _arcStart: root._glass ? 135 : -90
    readonly property real _arcSweep: root._glass ? 270 : 360

    implicitWidth:  Math.max(_size, 72)
    implicitHeight: root._top + _size + 4 + labelText.implicitHeight + (sublabel !== "" ? subText.implicitHeight : 0)
                    + root._bottom

    readonly property real _fraction: Math.max(0, Math.min(1, fraction))

    Rectangle {
        anchors.fill: parent
        anchors.margins: -3
        radius: 8
        visible: !root._glass
        color: root.selected ? Theme.widget.activeBackground : mouse.containsMouse ? Theme.widget.hoverBackground : "transparent"
    }
    // Glass: the card.
    Well {
        anchors.fill: parent
        visible: root._glass
        radius: 16
        border.color: root.selected ? Theme.colors.primary : Theme.glass.wellBorder
        border.width: root.selected ? 1.5 : 1
        Rectangle {
            anchors.fill: parent
            radius: 16
            color: Theme.widget.hoverBackground
            visible: mouse.containsMouse && !root.selected
        }
    }

    Item {
        id: ring
        y: root._top
        width: root._size
        height: root._size
        anchors.horizontalCenter: parent.horizontalCenter

        readonly property bool alarm: Qt.colorEqual(root.color, Theme.widget.colorWarn)
            || Qt.colorEqual(root.color, Theme.widget.colorCritical)

        GlowArc {
            visible: root._glass
            anchors.fill: parent
            value: root._fraction
            start: root._arcStart
            sweep: root._arcSweep
            thickness: root._thickness
            from: ring.alarm ? root.color : Theme.glass.meterFrom
            to: ring.alarm ? root.color : Theme.glass.meterTo
            hot: root.hot && !ring.alarm ? Theme.glass.meterHot : "transparent"
        }

        Shape {
            visible: !root._glass
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer

            // Track
            ShapePath {
                strokeColor: Theme.colors.outline
                strokeWidth: root._thickness
                fillColor:   "transparent"
                capStyle:    ShapePath.RoundCap

                PathAngleArc {
                    centerX: ring.width / 2
                    centerY: ring.height / 2
                    radiusX: (ring.width - root._thickness) / 2
                    radiusY: (ring.height - root._thickness) / 2
                    startAngle: root._arcStart
                    sweepAngle: root._arcSweep
                }
            }

            // Fill
            ShapePath {
                strokeColor: root.color
                strokeWidth: root._thickness
                fillColor:   "transparent"
                capStyle:    ShapePath.RoundCap

                PathAngleArc {
                    centerX: ring.width / 2
                    centerY: ring.height / 2
                    radiusX: (ring.width - root._thickness) / 2
                    radiusY: (ring.height - root._thickness) / 2
                    startAngle: root._arcStart
                    sweepAngle: Math.max(0.5, root._fraction * root._arcSweep)

                    Behavior on sweepAngle { NumberAnimation { duration: Theme.animation.duration } }
                }
            }
        }

        Text {
            anchors.centerIn: parent
            text:           root.value
            color:          root._glass ? Theme.widget.textColor : root.color
            font.family:    root._glass ? Theme.glass.mono : Theme.widget.fontFamily
            font.pixelSize: root._glass ? 16 : Theme.widget.fontSizeSmall
            font.bold:      true

            Behavior on color { ColorAnimation { duration: Theme.animation.duration } }
        }
    }

    Text {
        id: labelText
        anchors.top: ring.bottom
        anchors.topMargin: 4
        anchors.horizontalCenter: parent.horizontalCenter
        width:               root.width - (root._glass ? 16 : 0)
        horizontalAlignment: Text.AlignHCenter
        elide:               Text.ElideRight
        text:                root.label
        color:               Theme.widget.textColor
        font.family:         root._glass ? Theme.glass.sans : Theme.widget.fontFamily
        font.pixelSize:      root._glass ? Theme.widget.fontSize : Theme.widget.fontSizeSmall - 1
        font.weight:         root._glass ? Font.DemiBold : Font.Normal
    }

    Text {
        id: subText
        visible: root.sublabel !== ""
        anchors.top: labelText.bottom
        anchors.horizontalCenter: parent.horizontalCenter
        width:               root.width - (root._glass ? 16 : 0)
        horizontalAlignment: Text.AlignHCenter
        elide:               Text.ElideRight
        text:                root.sublabel
        color:               Theme.widget.textColorDim
        font.family:         root._glass ? Theme.glass.mono : Theme.widget.fontFamily
        font.pixelSize:      root._glass ? Theme.widget.fontSizeSmall : Theme.widget.fontSizeSmall - 2
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape:  Qt.PointingHandCursor
        onClicked:    root.clicked()
    }
}
