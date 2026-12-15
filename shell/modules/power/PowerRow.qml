pragma ComponentBehavior: Bound

import QtQuick

import qs.widgets

// PowerRow — a row of the power's settings: its name on the left, its choice beside it (its child).
Row {
    id: root

    property alias label: name.text
    default property alias choice: holder.data

    spacing: 12

    DimText {
        id: name
        anchors.verticalCenter: parent.verticalCenter
        width: 190
    }
    Item {
        id: holder
        anchors.verticalCenter: parent.verticalCenter
        width: childrenRect.width
        height: childrenRect.height
    }
}
