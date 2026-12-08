pragma ComponentBehavior: Bound

import QtQuick

import qs.themes
import qs.services
import qs.modules.common
import qs.modules.bluetooth

// ImageRow — one image: its tags, its size, when it was built, how many containers use it; and remove, which
// asks twice, and forces where containers still use it only when asked a third time.
Rectangle {
    id: root

    required property var image

    property int _armed: 0
    readonly property bool _busy: ContainersService.busy === root.image.id

    implicitHeight: 46
    radius: Theme.rounding.button
    color: hover.hovered ? Theme.widget.hoverBackground : "transparent"

    HoverHandler { id: hover }

    Text {
        id: glyph
        anchors { left: parent.left; leftMargin: 10; verticalCenter: parent.verticalCenter }
        text: "󰏗"
        color: root.image.containers > 0 ? Theme.colors.primary : Theme.widget.textColorDim
        font.family: Theme.widget.fontFamily
        font.pixelSize: Theme.widget.fontSize
    }

    Column {
        anchors { left: glyph.right; leftMargin: 12; right: remove.left; rightMargin: 10; verticalCenter: parent.verticalCenter }
        spacing: 2
        Text {
            width: parent.width
            text: (root.image.tags ?? []).length > 0 ? root.image.tags.join(", ") : Translation.tr("untagged") + " " + root.image.id.substring(0, 12)
            color: (root.image.tags ?? []).length > 0 ? Theme.widget.textColor : Theme.widget.textColorDim
            font.family: Theme.widget.fontFamily
            font.pixelSize: Theme.widget.fontSizeSmall
            elide: Text.ElideRight
        }
        Text {
            width: parent.width
            text: [Format.bytes(root.image.size), Format.ago(root.image.created * 1000),
                   root.image.containers > 0 ? root.image.containers + " " + Translation.tr(root.image.containers === 1 ? "container" : "containers") : Translation.tr("unused")]
                  .join("  ·  ")
            color: Theme.widget.textColorDim
            font.family: Theme.widget.fontFamily
            font.pixelSize: Theme.widget.fontSizeSmall - 1
        }
    }

    PillButton {
        id: remove
        anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
        visible: !root.image.protected && !root._busy
        danger: root._armed > 0
        glyph: "󰆴"
        text: root._armed === 0 ? "" : root._armed === 1 ? "Click again to remove"
            : "In use: click again to force"
        onClicked: {
            if (root._armed === 0) {
                root._armed = 1
            } else if (root._armed === 1 && root.image.containers > 0) {
                root._armed = 2
            } else {
                ContainersService.removeImage(root.image.id, root._armed === 2)
                root._armed = 0
            }
        }
    }
}
