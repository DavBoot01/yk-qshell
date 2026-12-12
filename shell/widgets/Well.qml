pragma ComponentBehavior: Bound

import QtQuick

import qs.themes

// Well — a card sunk into a glass surface (Theme.glass): a faint light at the top darkening to the glass's
// depth, a thin border, a light line along the top inside and a shade at the bottom. What it holds is laid
// over it, its children filling it; the padding is theirs.
//
//   Well {
//       implicitHeight: col.implicitHeight + 28
//       ColumnLayout { id: col; anchors.fill: parent; anchors.margins: 14; … }
//   }
Rectangle {
    id: root

    default property alias content: body.data

    radius: Theme.glass.radiusWell
    border.width: 1
    border.color: Theme.glass.wellBorder
    gradient: Gradient {
        GradientStop { position: 0.0;  color: Theme.glass.wellTop }
        GradientStop { position: 0.55; color: Theme.glass.wellBottom }
    }

    // The line at the top inside, and a shade over the last 12 px, as round as the well.
    Rectangle {
        id: relief
        anchors.fill: parent
        anchors.margins: 1
        radius: Math.max(0, root.radius - 1)

        readonly property real _h: Math.max(1, height)
        function _at(px: real): real { return Math.max(0, Math.min(1, px / _h)) }

        gradient: Gradient {
            GradientStop { position: 0; color: Qt.rgba(1, 1, 1, 0.12) }
            GradientStop { position: relief._at(1); color: Qt.rgba(1, 1, 1, 0.12) }
            GradientStop { position: relief._at(1.5); color: "transparent" }
            GradientStop { position: relief._at(relief._h - 12); color: "transparent" }
            GradientStop { position: 1; color: Qt.rgba(0, 0, 0, 0.35) }
        }
    }

    Item {
        id: body
        anchors.fill: parent
    }
}
