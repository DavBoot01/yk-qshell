pragma ComponentBehavior: Bound

import QtQuick

import qs.themes
import qs.services
import qs.modules.bluetooth

// ControlRow — one control of the camera, as its kind asks: a slider for a number, a switch for on and
// off, the choices of a menu, a button. Its name, its value, and a way back to its default where it is
// elsewhere. A control the camera sets itself now — an exposure time under automatic exposure — is shown
// and not set, and says why.
Column {
    id: root

    required property var control

    readonly property var c: root.control
    readonly property bool _settable: !root.c.inactive && !root.c.read_only
    readonly property bool _changed: root.c.default !== undefined && root.c.value !== root.c.default

    spacing: 6
    opacity: root._settable ? 1 : 0.55

    Item {
        width: parent.width
        height: 20

        Text {
            anchors { left: parent.left; verticalCenter: parent.verticalCenter }
            width: parent.width - value.width - back.width - 16
            text: Translation.tr(root.c.name)
            color: Theme.widget.textColor
            font.family: Theme.widget.fontFamily
            font.pixelSize: Theme.widget.fontSizeSmall
            elide: Text.ElideRight
        }
        Text {
            id: value
            anchors { right: back.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
            text: root.c.inactive ? Translation.tr("automatic")
                : root.c.type === "integer" ? String(slider._dragging ? slider._at : root.c.value)
                : root.c.type === "boolean" ? "" : ""
            color: Theme.widget.textColorDim
            font.family: Theme.widget.fontFamily
            font.pixelSize: Theme.widget.fontSizeSmall - 1
        }
        // Back to the default.
        Text {
            id: back
            anchors { right: parent.right; verticalCenter: parent.verticalCenter }
            visible: root._changed && root._settable && root.c.type !== "button"
            width: visible ? implicitWidth : 0
            text: "󰦛"
            color: backArea.containsMouse ? Theme.colors.primary : Theme.widget.textColorDim
            font.family: Theme.widget.fontFamily
            font.pixelSize: Theme.widget.fontSize
            MouseArea {
                id: backArea
                anchors.fill: parent
                anchors.margins: -4
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: CameraService.set(root.c.key, root.c.default)
            }
        }
        // On or off.
        Rectangle {
            visible: root.c.type === "boolean"
            anchors { right: back.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
            width: 34; height: 18; radius: 9
            color: root.c.value ? Theme.colors.primary : Theme.colors.outline
            Rectangle {
                x: root.c.value ? parent.width - width - 2 : 2
                anchors.verticalCenter: parent.verticalCenter
                width: 14; height: 14; radius: 7
                color: Theme.widget.textColor
                Behavior on x { NumberAnimation { duration: 120 } }
            }
            MouseArea {
                anchors.fill: parent
                enabled: root._settable
                cursorShape: Qt.PointingHandCursor
                onClicked: CameraService.set(root.c.key, !root.c.value)
            }
        }
    }

    RangeSlider {
        id: slider
        visible: root.c.type === "integer"
        width: parent.width
        enabled: root._settable
        value: root.c.value ?? 0
        min: root.c.min ?? 0
        max: root.c.max ?? 1
        step: root.c.step ?? 1
        origin: root.c.default ?? NaN
        onMoved: v => CameraService.set(root.c.key, v)
        onReleased: v => CameraService.set(root.c.key, v)
    }

    Flow {
        visible: root.c.type === "menu"
        width: parent.width
        spacing: 4
        Repeater {
            model: root.c.type === "menu" ? root.c.items : []
            delegate: PillButton {
                required property var modelData
                enabled: root._settable
                text: modelData.name
                on: root.c.value === modelData.value
                onClicked: CameraService.set(root.c.key, modelData.value)
            }
        }
    }

    PillButton {
        visible: root.c.type === "button"
        enabled: root._settable
        text: root.c.name
        onClicked: CameraService.set(root.c.key, 1)
    }
}
