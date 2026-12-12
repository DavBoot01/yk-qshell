pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Shapes

import qs.themes

// Ring — a share as an arc round a faint track, from the top, clockwise: a gauge small enough for a line
// of text.
//
//   Ring { fraction: 0.63; color: Theme.colors.primary }
Item {
    id: root

    property real  fraction: 0              // [0–1], clamped
    property color color: Theme.colors.primary
    property color trackColor: Theme.colors.outline
    property real  size: 20
    property real  thickness: 3.5

    readonly property real _fraction: Math.max(0, Math.min(1, root.fraction))
    readonly property real _r: (root.size - root.thickness) / 2

    implicitWidth:  root.size
    implicitHeight: root.size

    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            strokeColor: root.trackColor
            strokeWidth: root.thickness
            fillColor:   "transparent"
            PathAngleArc {
                centerX: root.size / 2; centerY: root.size / 2
                radiusX: root._r; radiusY: root._r
                startAngle: -90; sweepAngle: 360
            }
        }
        ShapePath {
            strokeColor: root.color
            strokeWidth: root.thickness
            fillColor:   "transparent"
            capStyle:    ShapePath.RoundCap
            PathAngleArc {
                centerX: root.size / 2; centerY: root.size / 2
                radiusX: root._r; radiusY: root._r
                startAngle: -90
                sweepAngle: Math.max(0.5, root._fraction * 360)
                Behavior on sweepAngle { NumberAnimation { duration: Theme.animation.duration } }
            }
        }
    }
}
