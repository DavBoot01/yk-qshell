pragma ComponentBehavior: Bound

import QtQuick

import qs.themes
import qs.services
import qs.modules.common
import qs.modules.bluetooth

// CameraPanel — the camera, live, in the middle of the screen (CameraMenu, contentId "camera"): the picture
// as a mirror, or as the others see it; how many pictures a second arrive, and the format; and, when there
// is no picture, why. The camera is on while the panel is open, and its light with it. Space or M turns
// the mirror; Esc closes.
FocusScope {
    id: root
    focus: true

    readonly property real preferredWidth: 720
    readonly property real preferredHeight: 600

    property bool mirror: true

    Component.onCompleted: {
        CameraService.wanted = true
        root.forceActiveFocus()
    }
    Component.onDestruction: CameraService.wanted = false

    Keys.onPressed: event => {
        if (event.key === Qt.Key_Escape) PanelManager.close()
        else if (event.key === Qt.Key_Space || event.key === Qt.Key_M) root.mirror = !root.mirror
        else return
        event.accepted = true
    }

    Row {
        id: head
        anchors { top: parent.top; left: parent.left; right: parent.right }
        spacing: 10
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: "󰄀"
            color: CameraService.live ? Theme.colors.primary : Theme.widget.textColorDim
            font.family: Theme.widget.fontFamily
            font.pixelSize: Theme.widget.fontSize + 4
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width - mirrorButton.width - 40
            text: Translation.tr("Camera") + (CameraService.format
                ? "  ·  " + CameraService.format.width + "×" + CameraService.format.height + " " + CameraService.format.format.toUpperCase()
                  + "  ·  " + CameraService.fps + " / " + CameraService.format.fps + " fps" : "")
            color: Theme.widget.textColor
            font.family: Theme.widget.fontFamily
            font.pixelSize: Theme.widget.fontSize
            elide: Text.ElideRight
        }
        PillButton {
            id: mirrorButton
            anchors.verticalCenter: parent.verticalCenter
            glyph: "󰓡"
            text: root.mirror ? "Mirror" : "As others see you"
            on: root.mirror
            onClicked: root.mirror = !root.mirror
        }
    }

    Rectangle {
        id: frame
        anchors { top: head.bottom; topMargin: 12; left: parent.left; right: parent.right; bottom: parent.bottom }
        radius: Theme.rounding.button
        color: Qt.rgba(0, 0, 0, 0.35)
        clip: true

        // Two pictures, one over the other: the new one is shown only once it is decoded, without a blink.
        Repeater {
            id: pictures
            model: 2
            delegate: Image {
                required property int index
                anchors.fill: parent
                anchors.margins: 4
                fillMode: Image.PreserveAspectFit
                asynchronous: false
                cache: false
                smooth: true
                visible: index === root._front && status === Image.Ready
                mirror: root.mirror
            }
        }

        Text {
            anchors.centerIn: parent
            visible: !CameraService.live
            width: parent.width - 60
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            text: CameraService.problem !== "" ? "󰗟  " + CameraService.problem : Translation.tr("Turning the camera on…")
            color: CameraService.problem !== "" ? Theme.widget.colorWarn : Theme.widget.textColorDim
            font.family: Theme.widget.fontFamily
            font.pixelSize: Theme.widget.fontSize
        }

        // The camera is on.
        Rectangle {
            anchors { top: parent.top; right: parent.right; margins: 12 }
            visible: CameraService.live
            width: 10; height: 10; radius: 5
            color: Theme.widget.colorCritical
        }
    }

    property int _front: 0
    Connections {
        target: CameraService
        function onPictureChanged(): void {
            if (CameraService.picture === "")
                return
            const back = 1 - root._front
            pictures.itemAt(back).source = CameraService.picture
            root._front = back
        }
    }
}
