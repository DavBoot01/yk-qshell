pragma ComponentBehavior: Bound

import QtQuick

import qs.themes

// Card — a section of a page: as glass has it (Theme.glass), a card sunk into the glass (Well) with its
// padding; otherwise nothing of its own, its content laid out as if it were not there. As tall as what it
// holds, which fills its width.
//
//   Card { width: parent.width; Column { width: parent.width; … } }
Item {
    id: root

    default property alias content: body.data

    readonly property bool _glass: Theme.glass.enabled
    property real padding: root._glass ? 14 : 0
    property real radius: 16

    implicitHeight: body.childrenRect.height + root.padding * 2

    Well {
        anchors.fill: parent
        visible: root._glass
        radius: root.radius
    }

    Item {
        id: body
        x: root.padding
        y: root.padding
        width: root.width - root.padding * 2
        height: childrenRect.height
    }
}
