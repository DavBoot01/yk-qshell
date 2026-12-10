pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls.Basic as QC

import qs.themes
import qs.services
import qs.widgets

// CameraPanel — the cameras, in the middle of the screen (CameraMenu, contentId "camera"), as a camera
// application has them:
//
//   left    the picture, live, as a mirror or as others see it; the camera's name, its format and how many
//           pictures a second arrive; when there is none, why
//   right   in views: Camera — which camera, its format, its size and its rate — and the camera's own
//           controls, grouped: Basic, Exposure, Color, Advanced (only those it has); at the foot, every
//           control back to its default; and Profiles, the controls saved by name, applied, and one given
//           at every start
//
// Everything comes from CameraService, from the Plugin camera. The camera is on while the panel is open,
// and its light with it. Tab and Shift+Tab turn the view; M turns the mirror; Esc closes.
FocusScope {
    id: root

    // Done here (a choice made, an action that leaves): whoever shows it closes it.
    signal done()
    focus: true

    readonly property real preferredWidth: 1280
    readonly property real preferredHeight: 640

    property bool mirror: true

    readonly property var cam: CameraService.camera
    readonly property var _groups: [
        { "id": "camera", "icon": "󰄀", "label": "Camera" },
        { "id": "basic", "icon": "󰃟", "label": "Basic" },
        { "id": "exposure", "icon": "󰖨", "label": "Exposure" },
        { "id": "color", "icon": "󰏘", "label": "Color" },
        { "id": "advanced", "icon": "󰒓", "label": "Advanced" },
        { "id": "profiles", "icon": "󰆓", "label": "Profiles" }
    ]
    readonly property var _views: root._groups.filter(g => g.id === "camera" || g.id === "profiles" || CameraService.controls.some(c => c.group === g.id))

    Component.onCompleted: {
        CameraService.want(true)
        root.forceActiveFocus()
    }
    Component.onDestruction: CameraService.want(false)

    Keys.onPressed: event => {
        if (event.key === Qt.Key_Escape) root.done()
        else if (event.key === Qt.Key_M) root.mirror = !root.mirror
        else if (event.key === Qt.Key_Tab) CameraMenu.view = tabs.turned(1)
        else if (event.key === Qt.Key_Backtab) CameraMenu.view = tabs.turned(-1)
        else return
        event.accepted = true
    }

    // ── The picture ───────────────────────────────────────────────────────────
    Item {
        id: left
        anchors { top: parent.top; left: parent.left; bottom: parent.bottom }
        width: parent.width - side.width - 20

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
            Column {
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width - mirrorButton.width - 40
                Text {
                    width: parent.width
                    text: root.cam ? root.cam.name : Translation.tr("Camera")
                    color: Theme.widget.textColor
                    font.family: Theme.widget.fontFamily
                    font.pixelSize: Theme.widget.fontSize
                    font.bold: true
                    elide: Text.ElideRight
                }
                Text {
                    width: parent.width
                    text: root.cam ? root.cam.device + "  ·  " + root.cam.width + "×" + root.cam.height + " " + root.cam.format.toUpperCase()
                                     + "  ·  " + CameraService.fps + " / " + Math.min(root.cam.fps, root.cam.preview_fps) + " fps" : ""
                    color: Theme.widget.textColorDim
                    font.family: Theme.widget.fontFamily
                    font.pixelSize: Theme.widget.fontSizeSmall - 1
                    elide: Text.ElideRight
                }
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

            // Two pictures: the one shown, and the next, loading behind it. The next is shown only once it is
            // decoded; one that does not decode — a JPEG the camera cut short — is never shown, and the last
            // good one stays. So the picture never blinks.
            Repeater {
                id: pictures
                model: 2
                delegate: Image {
                    required property int index
                    anchors.fill: parent
                    anchors.margins: 4
                    fillMode: Image.PreserveAspectFit
                    cache: false
                    smooth: true
                    asynchronous: true
                    visible: index === root._front && CameraService.live
                    onStatusChanged: if (status === Image.Ready && index !== root._front) root._front = index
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
    }

    property int _front: 0
    Connections {
        target: CameraService
        function onPictureChanged(): void {
            if (CameraService.picture === "")
                return
            pictures.itemAt(1 - root._front).source = CameraService.picture
        }
    }

    // ── The settings ──────────────────────────────────────────────────────────
    Item {
        id: side
        anchors { top: parent.top; right: parent.right; bottom: parent.bottom }
        width: 600

        ViewTabs {
            id: tabs
            anchors { top: parent.top; horizontalCenter: parent.horizontalCenter }
            views: root._views.map(v => ({ "id": v.id, "icon": v.icon, "label": v.label, "count": 0 }))
            current: root._views.some(v => v.id === CameraMenu.view) ? CameraMenu.view : "camera"
            onChosen: id => CameraMenu.view = id
        }

        Banner {
            id: banner
            anchors { top: tabs.bottom; topMargin: visible ? 10 : 0; left: parent.left; right: parent.right }
            level: CameraService.lastError !== "" ? 2 : 0
            glyph: level === 2 ? "󰀨" : "󰄬"
            text: CameraService.lastError
        }

        QC.ScrollView {
            id: scroll
            anchors { top: banner.bottom; topMargin: 12; left: parent.left; right: parent.right; bottom: foot.top; bottomMargin: 8 }
            clip: true
            QC.ScrollBar.horizontal.policy: QC.ScrollBar.AlwaysOff

            Column {
                width: scroll.availableWidth - 12
                spacing: 16

                CapturePage {
                    visible: tabs.current === "camera"
                    width: parent.width
                }
                ProfilesPage {
                    visible: tabs.current === "profiles"
                    width: parent.width
                }

                Repeater {
                    model: tabs.current === "camera" || tabs.current === "profiles" ? [] : CameraService.controls.filter(c => c.group === tabs.current)
                    delegate: ControlRow {
                        required property var modelData
                        width: parent.width
                        control: modelData
                    }
                }
            }
        }

        Row {
            id: foot
            anchors { bottom: parent.bottom; right: parent.right }
            spacing: 6
            visible: tabs.current !== "camera" && tabs.current !== "profiles"
            PillButton {
                glyph: "󰦛"
                text: "Every control to its default"
                onClicked: CameraService.reset()
            }
        }
    }
}
