pragma ComponentBehavior: Bound

import QtQuick

import qs.themes
import qs.services
import qs.modules.common
import qs.modules.bluetooth

// CapturePage — which camera, and how it captures: the cameras of the host, the one captured marked; its
// formats the Plugin captures; their sizes, the largest first; their rates. A choice takes effect at
// once, the picture with it, and is kept for the next time.
Column {
    id: root

    spacing: 14

    readonly property var cam: CameraService.camera
    readonly property var _device: CameraService.devices.find(d => root.cam && d.device === root.cam.device) ?? null
    readonly property var _formats: root._device ? root._device.formats.filter(f => f.supported) : []
    readonly property var _format: root._formats.find(f => root.cam && f.format === root.cam.format) ?? null
    readonly property var _size: root._format ? root._format.sizes.find(s => s.width === root.cam.width && s.height === root.cam.height) ?? null : null

    // What a camera is chosen with: the format kept where it has it, else its first; the size kept where
    // it has it, else the largest up to 1280x720; the fastest rate there.
    function _choose(d: var): void {
        const formats = d.formats.filter(f => f.supported)
        if (formats.length === 0)
            return
        const f = formats.find(x => root.cam && x.format === root.cam.format) ?? formats.find(x => x.format === "mjpeg") ?? formats[0]
        const s = f.sizes.find(x => root.cam && x.width === root.cam.width && x.height === root.cam.height)
            ?? f.sizes.find(x => x.width * x.height <= 1280 * 720) ?? f.sizes[f.sizes.length - 1]
        CameraService.select(d.device, f.format, s.width, s.height, s.fps[0] ?? 30)
    }

    function _withFormat(f: var): void {
        const s = f.sizes.find(x => x.width === root.cam.width && x.height === root.cam.height)
            ?? f.sizes.find(x => x.width * x.height <= 1280 * 720) ?? f.sizes[f.sizes.length - 1]
        CameraService.select(root.cam.device, f.format, s.width, s.height, s.fps[0] ?? 30)
    }

    // ── Cameras ───────────────────────────────────────────────────────────────
    Caption { label: "Cameras" }
    Column {
        width: parent.width
        spacing: 4
        Repeater {
            model: CameraService.devices
            delegate: Rectangle {
                id: cameraRow
                required property var modelData
                readonly property bool _current: root.cam && root.cam.device === modelData.device
                readonly property bool _usable: modelData.formats.some(f => f.supported)
                width: parent.width
                height: 44
                radius: Theme.rounding.button
                color: cameraRow._current ? Theme.widget.activeBackground
                     : rowArea.containsMouse && cameraRow._usable ? Theme.widget.hoverBackground : Theme.widget.subtleBackground
                opacity: cameraRow._usable ? 1 : 0.5
                Text {
                    id: rowGlyph
                    anchors { left: parent.left; leftMargin: 12; verticalCenter: parent.verticalCenter }
                    text: cameraRow._current ? "󰄀" : "󰄁"
                    color: cameraRow._current ? Theme.colors.primary : Theme.widget.textColorDim
                    font.family: Theme.widget.fontFamily
                    font.pixelSize: Theme.widget.fontSize
                }
                Column {
                    anchors { left: rowGlyph.right; leftMargin: 10; right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
                    Text {
                        width: parent.width
                        text: cameraRow.modelData.name
                        color: Theme.widget.textColor
                        font.family: Theme.widget.fontFamily
                        font.pixelSize: Theme.widget.fontSizeSmall
                        font.bold: cameraRow._current
                        elide: Text.ElideRight
                    }
                    Text {
                        width: parent.width
                        text: cameraRow.modelData.device + "  ·  " + (cameraRow._usable
                            ? cameraRow.modelData.formats.filter(f => f.supported).map(f => f.format.toUpperCase()).join(", ")
                            : Translation.tr("no format the shell shows") + " (" + cameraRow.modelData.formats.map(f => f.format.toUpperCase()).join(", ") + ")")
                        color: Theme.widget.textColorDim
                        font.family: Theme.widget.fontFamily
                        font.pixelSize: Theme.widget.fontSizeSmall - 1
                        elide: Text.ElideRight
                    }
                }
                MouseArea {
                    id: rowArea
                    anchors.fill: parent
                    hoverEnabled: true
                    enabled: cameraRow._usable && !cameraRow._current && CameraService.busy === ""
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root._choose(cameraRow.modelData)
                }
            }
        }
        Text {
            visible: CameraService.devices.length === 0
            text: Translation.tr("Looking for cameras…")
            color: Theme.widget.textColorDim
            font.family: Theme.widget.fontFamily
            font.pixelSize: Theme.widget.fontSizeSmall
        }
    }

    // ── Format ────────────────────────────────────────────────────────────────
    Caption { label: "Format"; visible: root._formats.length > 0 }
    Flow {
        width: parent.width
        spacing: 4
        Repeater {
            model: root._formats
            delegate: PillButton {
                required property var modelData
                text: modelData.format === "mjpeg" ? "MJPEG" : modelData.format === "yuyv" ? "YUYV" : modelData.format.toUpperCase()
                on: root.cam !== null && root.cam.format === modelData.format
                enabled: CameraService.busy === ""
                onClicked: if (!on) root._withFormat(modelData)
            }
        }
    }
    Text {
        visible: root.cam && root.cam.format === "yuyv"
        width: parent.width
        wrapMode: Text.WordWrap
        text: Translation.tr("YUYV is uncompressed: the camera gives fewer pictures a second at large sizes, and the preview is encoded by the Plugin")
        color: Theme.widget.textColorDim
        font.family: Theme.widget.fontFamily
        font.pixelSize: Theme.widget.fontSizeSmall - 1
    }

    // ── Size ──────────────────────────────────────────────────────────────────
    Caption { label: "Resolution"; visible: root._format !== null }
    Flow {
        width: parent.width
        spacing: 4
        Repeater {
            model: root._format ? root._format.sizes : []
            delegate: PillButton {
                required property var modelData
                text: modelData.width + "×" + modelData.height
                on: root.cam !== null && root.cam.width === modelData.width && root.cam.height === modelData.height
                enabled: CameraService.busy === ""
                onClicked: if (!on) CameraService.select(root.cam.device, root.cam.format, modelData.width, modelData.height,
                                                          modelData.fps.includes(root.cam.fps) ? root.cam.fps : (modelData.fps[0] ?? 30))
            }
        }
    }

    // ── Rate ──────────────────────────────────────────────────────────────────
    Caption { label: "Frame rate"; visible: root._size !== null }
    Flow {
        width: parent.width
        spacing: 4
        Repeater {
            model: root._size ? root._size.fps : []
            delegate: PillButton {
                required property var modelData
                text: modelData + " fps"
                on: root.cam && root.cam.fps === modelData
                enabled: CameraService.busy === ""
                onClicked: if (!on) CameraService.select(root.cam.device, root.cam.format, root.cam.width, root.cam.height, modelData)
            }
        }
    }
}
