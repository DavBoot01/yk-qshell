pragma ComponentBehavior: Bound

import QtQuick

import qs.themes

// GlassPanel — a surface of glass (Theme.glass): a bar's island, a popover, a panel. What it holds is laid
// over it, its children filling it.
//
// From the bottom up:
//   rim        a 1 px edge, lit at the top and cyan at the bottom (a vertical gradient: QML's Rectangle has
//              no diagonal one, and the 165° of the design reads the same at the heights of the shell)
//   fill       tinted glass, darkening downwards
//   relief     a light line and a glow at the top, a shade at the bottom: it reads as domed
//   content
// The relief is a gradient of a rectangle as round as the fill, so nothing needs clipping at the corners.
// The blur of what is behind is the compositor's (README, Blur).
//
//   GlassPanel {
//       radius: Theme.glass.radiusIsland
//       Row { anchors.centerIn: parent; … }
//   }
Item {
    id: root

    default property alias content: body.data

    property real radius:     Theme.glass.radiusPanel

    // ── Rim ───────────────────────────────────────────────────────────────────
    Rectangle {
        anchors.fill: parent
        radius: root.radius
        gradient: Gradient {
            GradientStop { position: 0.0; color: Theme.glass.rimLight }
            GradientStop { position: 0.3; color: Theme.glass.rimMid }
            GradientStop { position: 0.6; color: Theme.glass.rimFade }
            GradientStop { position: 1.0; color: Theme.glass.rimCyan }
        }
    }

    // ── Fill ──────────────────────────────────────────────────────────────────
    Rectangle {
        id: fill
        anchors.fill: parent
        anchors.margins: 1
        radius: Math.max(0, root.radius - 1)
        gradient: Gradient {
            GradientStop { position: 0.0;  color: Theme.glass.glassTop }
            GradientStop { position: 0.38; color: Theme.glass.glassMid }
            GradientStop { position: 1.0;  color: Theme.glass.glassBottom }
        }
    }

    // ── Relief ────────────────────────────────────────────────────────────────
    // Over the fill, as round: the top line (1 px), the glow fading from it, clear in the middle, the shade
    // at the bottom. The stops are in pixels, turned into the gradient's positions.
    Rectangle {
        id: relief
        anchors.fill: fill
        radius: fill.radius

        readonly property real _h: Math.max(1, height)
        function _at(px: real): real { return Math.max(0, Math.min(1, px / _h)) }

        gradient: Gradient {
            GradientStop { position: 0; color: Theme.glass.topLine }
            GradientStop { position: relief._at(1); color: Theme.glass.topGlow }
            GradientStop { position: relief._at(Theme.glass.topGlowHeight); color: "transparent" }
            GradientStop {
                position: relief._at(relief._h - Theme.glass.bottomShadeHeight)
                color: "transparent"
            }
            GradientStop { position: 1; color: Theme.glass.bottomShade }
        }
    }

    // ── Content ───────────────────────────────────────────────────────────────
    Item {
        id: body
        anchors.fill: parent
    }
}
