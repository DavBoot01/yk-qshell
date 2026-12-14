pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects

import qs.themes

// GlowBar — a share as a bar on a track, as glass has it (Theme.glass): its fill a gradient laid along the
// whole track (from `from` through `to`, and on to `hot` where it is given), so a short fill is the
// colour of where it ends, and a glow about the fill. Across (`vertical` false) from the left, or up from
// the bottom. Its thickness is its height (width, upright).
//
//   GlowBar { width: 120; height: 6; value: 0.77 }
//   GlowBar { vertical: true; width: 24; height: 120; value: core / 100 }
Item {
    id: root

    property real value: 0                  // [0–1], clamped
    property bool vertical: false
    property color from: Theme.glass.meterFrom
    property color to: Theme.glass.meterTo
    // A third colour at the track's end ("transparent": none): a temperature's.
    property color hot: "transparent"
    property color track: Theme.glass.meterTrack
    property bool glow: true
    // Whether the fill reaches a new value in a short animation: each frame is the glow drawn again; off
    // for a meter read every second, as the bar's are.
    property bool animated: true
    // The least the fill shows while the value is above naught.
    property real minimum: Math.min(6, root.vertical ? root.width : root.height)

    readonly property real _value: Math.max(0, Math.min(1, root.value))
    readonly property real _length: root.vertical ? root.height : root.width
    readonly property real _fill: root._value > 0 ? Math.max(root.minimum, root._length * root._value) : 0
    // The gradient's stops in the fill's own length, so that it reads along the track.
    readonly property real _k: root._fill > 0 ? root._length / root._fill : 1
    readonly property bool _hot: root.hot.a > 0
    readonly property real _radius: (root.vertical ? root.width : root.height) / 2

    implicitWidth: root.vertical ? 8 : 120
    implicitHeight: root.vertical ? 120 : 6

    Rectangle {
        anchors.fill: parent
        radius: Math.min(root._radius, 6)
        color: root.track
    }

    Rectangle {
        id: fill
        visible: root._fill > 0
        x: 0
        y: root.vertical ? root.height - root._fill : 0
        width: root.vertical ? root.width : root._fill
        height: root.vertical ? root._fill : root.height
        radius: Math.min(root._radius, 6)
        Behavior on width { enabled: root.animated && !root.vertical; NumberAnimation { duration: Theme.animation.duration } }
        Behavior on height { enabled: root.animated && root.vertical; NumberAnimation { duration: Theme.animation.duration } }
        Behavior on y { enabled: root.animated; NumberAnimation { duration: Theme.animation.duration } }

        gradient: Gradient {
            orientation: root.vertical ? Gradient.Vertical : Gradient.Horizontal
            // Upright, the start of the track is the fill's bottom.
            GradientStop { position: root.vertical ? 1 : 0; color: root.from }
            GradientStop {
                position: root.vertical ? 1 - Math.min(1, (root._hot ? 0.55 : 1) * root._k) : Math.min(1, (root._hot ? 0.55 : 1) * root._k)
                color: root.to
            }
            GradientStop {
                position: root.vertical ? 1 - Math.min(1, root._k) : Math.min(1, root._k)
                color: root._hot ? root.hot : root.to
            }
        }

        layer.enabled: root.glow && Theme.glass.enabled
        layer.effect: MultiEffect {
            shadowEnabled: true
            shadowColor: Theme.glass.meterGlow
            shadowBlur: 0.6
            shadowHorizontalOffset: 0
            shadowVerticalOffset: 0
            autoPaddingEnabled: true
        }
    }
}
