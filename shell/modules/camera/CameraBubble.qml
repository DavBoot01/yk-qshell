pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick

import qs.themes
import qs.services
import qs.widgets
import qs.containers

// CameraBubble — the camera at hand, in a speech bubble (BubblePanel) whose tip points at the bar's camera
// chip: opened by a right click on it, or `qs ipc call camera bubble`.
//
//   which camera          a line that opens into the list; 󰒓 opens the panel, for the rest
//   the picture           small, as a mirror; the countdown over it, and the time of a recording
//   take, record          a still, or a recording started — or stopped —, each after its delay
//   the options           the delays, the sound recorded, the encoder; all kept
//   the foot              the folders, and the last file made, which a click opens
//
// Space takes a still; R starts or stops a recording; Esc closes. A recording goes on with the bubble shut:
// the chip in the bar shows its time. Everything goes through CameraService.
BubbleMenu {
    id: root

    contentId: "camera-bubble"
    bodyWidth: 340
    // The camera runs while the bubble shows it.
    onShownChanged: CameraService.want(root.shown)

    readonly property bool opened: root.shown

    function open(anchor: Item): void { root.show(anchor) }
    function close(): void { root.hide() }

    property var chips: []
    function register(chip: Item): void { root.chips = root.chips.concat([chip]) }
    function unregister(chip: Item): void { root.chips = root.chips.filter(c => c !== chip) }
    function openOn(screenName: string): string {
        if (root.shown) {
            root.hide()
            return "closed"
        }
        const chip = root.chips.find(c => c._resolvedScreen?.name === screenName) ?? root.chips[0]
        if (!chip)
            return "no camera chip in the bar"
        root.show(chip)
        return "opened"
    }

    // The last file made, and what went wrong last.
    property string lastPath: ""
    property string lastKind: ""
    property string lastError: ""

    Connections {
        target: CameraService
        function onSaved(kind: string, path: string): void {
            root.lastPath = path
            root.lastKind = kind
            root.lastError = ""
            if (kind === "photo")
                root.photoSaved()
        }
        function onFailed(kind: string, line: string): void { root.lastError = line }
    }

    function clock(s: int): string {
        const m = Math.floor(s / 60), r = s % 60
        return (m < 10 ? "0" : "") + m + ":" + (r < 10 ? "0" : "") + r
    }

    component Label: Text {
        property string label
        width: 62
        text: Translation.tr(label)
        color: Theme.widget.textColorDim
        font.family: Theme.widget.fontFamily
        font.pixelSize: Theme.widget.fontSizeSmall - 1
        elide: Text.ElideRight
    }

    readonly property var _delays: [0, 3, 5, 10].map(n => ({ "id": n, "label": n === 0 ? "0" : n + "s" }))

    // A still written: the bubble's shutter flashes.
    signal photoSaved()

    content: Component {
        FocusScope {
            Component.onCompleted: keys.forceActiveFocus()
            Connections {
                target: root
                function onPhotoSaved(): void { flash.restart() }
            }
            id: keys
            width: parent.width
            implicitHeight: body.implicitHeight
            height: body.implicitHeight
            focus: true

            Keys.onPressed: event => {
                if (event.key === Qt.Key_Escape) root.hide()
                else if (event.key === Qt.Key_Space) CameraService.photo()
                else if (event.key === Qt.Key_R) CameraService.recordingNow ? CameraService.stopRecording() : CameraService.startRecording()
                else return
                event.accepted = true
            }

            Column {
                id: body
                width: parent.width
                spacing: 8

                // ── Which camera ──────────────────────────────────────────────
                Item {
                    width: parent.width
                    height: cameraChoice.height
                    ChoiceList {
                        id: cameraChoice
                        anchors { left: parent.left; right: panelButton.left; rightMargin: 4 }
                        glyph: "󰄀"
                        empty: Translation.tr("Camera")
                        current: CameraService.camera ? CameraService.camera.device : ""
                        options: CameraService.devices.map(d => ({ "key": d.device, "text": d.name, "enabled": d.formats.some(f => f.supported) && !CameraService.recordingNow }))
                        onChosen: key => {
                            const d = CameraService.devices.find(x => x.device === key)
                            if (d)
                                CameraService.selectDevice(d)
                        }
                    }
                    Rectangle {
                        id: panelButton
                        anchors { right: parent.right; top: parent.top }
                        width: 24; height: 24
                        radius: Theme.rounding.button
                        color: panelArea.containsMouse ? Theme.widget.activeBackground : Theme.widget.hoverBackground
                        Text {
                            anchors.centerIn: parent
                            text: "󰒓"
                            color: Theme.widget.textColor
                            font.family: Theme.widget.fontFamily
                            font.pixelSize: Theme.widget.fontSizeSmall
                        }
                        MouseArea {
                            id: panelArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                root.hide()
                                CameraMenu.open(CameraMenu.focusedScreen(), "camera")
                            }
                        }
                    }
                }

                // ── The picture ───────────────────────────────────────────────
                Rectangle {
                    id: frame
                    width: parent.width
                    height: Math.round(width * 9 / 16)
                    radius: Theme.rounding.button
                    color: Qt.rgba(0, 0, 0, 0.35)
                    clip: true

                    // As in the panel: the next picture is shown once it is decoded, so it never blinks.
                    Repeater {
                        id: pictures
                        model: 2
                        delegate: Image {
                            required property int index
                            anchors.fill: parent
                            fillMode: Image.PreserveAspectFit
                            cache: false
                            asynchronous: true
                            mirror: true
                            sourceSize.width: 640
                            visible: index === frame.front && CameraService.live
                            onStatusChanged: if (status === Image.Ready && index !== frame.front) frame.front = index
                        }
                    }
                    property int front: 0
                    Connections {
                        target: CameraService
                        enabled: root.shown
                        function onPictureChanged(): void {
                            if (CameraService.picture !== "")
                                pictures.itemAt(1 - frame.front).source = CameraService.picture
                        }
                    }

                    Text {
                        anchors.centerIn: parent
                        visible: !CameraService.live
                        width: parent.width - 30
                        horizontalAlignment: Text.AlignHCenter
                        wrapMode: Text.WordWrap
                        text: CameraService.problem !== "" ? "󰗟  " + CameraService.problem : Translation.tr("Turning the camera on…")
                        color: CameraService.problem !== "" ? Theme.widget.colorWarn : Theme.widget.textColorDim
                        font.family: Theme.widget.fontFamily
                        font.pixelSize: Theme.widget.fontSizeSmall
                    }

                    // The countdown; a click on it stops it.
                    Rectangle {
                        anchors.fill: parent
                        visible: CameraService.countdown > 0
                        color: Qt.rgba(0, 0, 0, 0.35)
                        Column {
                            anchors.centerIn: parent
                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: CameraService.countdown
                                color: "white"
                                font.family: Theme.widget.fontFamily
                                font.pixelSize: 56
                                font.bold: true
                            }
                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: Translation.tr(CameraService.countdownFor === "record" ? "recording in" : "still in") + " · " + Translation.tr("click to stop")
                                color: "white"
                                font.family: Theme.widget.fontFamily
                                font.pixelSize: Theme.widget.fontSizeSmall - 1
                            }
                        }
                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: CameraService.cancelCountdown()
                        }
                    }

                    // A recording: its time, top left.
                    Rectangle {
                        anchors { top: parent.top; left: parent.left; margins: 8 }
                        visible: CameraService.recordingNow
                        width: rec.implicitWidth + 14
                        height: 20
                        radius: 10
                        color: Qt.rgba(0, 0, 0, 0.55)
                        Text {
                            id: rec
                            anchors.centerIn: parent
                            text: "● " + root.clock(CameraService.recordSeconds)
                            color: Theme.widget.colorCritical
                            font.family: Theme.widget.fontFamily
                            font.pixelSize: Theme.widget.fontSizeSmall - 1
                            font.bold: true
                        }
                    }

                    // The shutter: a white flash when a still is written.
                    Rectangle {
                        id: flashRect
                        anchors.fill: parent
                        color: "white"
                        opacity: 0
                    }
                    NumberAnimation {
                        id: flash
                        target: flashRect; property: "opacity"; from: 0.8; to: 0; duration: 350
                    }
                }

                // ── Take, record ──────────────────────────────────────────────
                Row {
                    id: actions
                    width: parent.width
                    spacing: 6
                    Repeater {
                        model: ["photo", "record"]
                        delegate: Rectangle {
                            id: action
                            required property string modelData
                            readonly property bool _photo: action.modelData === "photo"
                            readonly property bool _counting: CameraService.countdownFor === action.modelData && CameraService.countdown > 0
                            readonly property bool _stop: !action._photo && CameraService.recordingNow
                            readonly property bool _enabled: action._photo ? !CameraService.taking && CameraService.countdown === 0
                                                                           : !CameraService.stopping && (action._counting || action._stop || CameraService.countdown === 0)
                            width: (actions.width - actions.spacing) / 2
                            height: 32
                            radius: Theme.rounding.button
                            opacity: action._enabled ? 1 : 0.5
                            color: action._stop ? Qt.rgba(Theme.widget.colorCritical.r, Theme.widget.colorCritical.g, Theme.widget.colorCritical.b, actArea.containsMouse ? 0.32 : 0.22)
                                 : actArea.containsMouse ? Theme.widget.activeBackground : Theme.widget.hoverBackground
                            Row {
                                anchors.centerIn: parent
                                spacing: 6
                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: action._photo ? "󰄀" : action._stop ? "󰓛" : "󰑊"
                                    color: action._photo ? Theme.widget.textColor : Theme.widget.colorCritical
                                    font.family: Theme.widget.fontFamily
                                    font.pixelSize: Theme.widget.fontSize
                                }
                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: action._counting ? Translation.tr("Cancel") + " · " + CameraService.countdown
                                        : action._photo ? Translation.tr(CameraService.taking ? "Taking…" : "Take")
                                        : action._stop ? Translation.tr("Stop") + " · " + root.clock(CameraService.recordSeconds)
                                        : Translation.tr("Record")
                                    color: Theme.widget.textColor
                                    font.family: Theme.widget.fontFamily
                                    font.pixelSize: Theme.widget.fontSizeSmall
                                    font.bold: true
                                }
                            }
                            MouseArea {
                                id: actArea
                                anchors.fill: parent
                                hoverEnabled: true
                                enabled: action._enabled
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    root.lastError = ""
                                    if (action._counting) CameraService.cancelCountdown()
                                    else if (action._photo) CameraService.photo()
                                    else if (action._stop) CameraService.stopRecording()
                                    else CameraService.startRecording()
                                }
                            }
                        }
                    }
                }

                Text {
                    visible: root.lastError !== ""
                    width: parent.width
                    wrapMode: Text.WordWrap
                    maximumLineCount: 3
                    elide: Text.ElideRight
                    text: "󰀨  " + root.lastError
                    color: Theme.widget.colorCritical
                    font.family: Theme.widget.fontFamily
                    font.pixelSize: Theme.widget.fontSizeSmall - 1
                }

                // ── The options ───────────────────────────────────────────────
                Grid {
                    id: optionsGrid
                    width: parent.width
                    columns: 2
                    columnSpacing: 8
                    rowSpacing: 4
                    verticalItemAlignment: Grid.AlignVCenter
                    readonly property real labelWidth: 62

                    Label { label: "Still in" }
                    Segments {
                        options: root._delays
                        current: CameraService.photoDelay
                        onChosen: id => CameraService.setOption("photoDelay", id)
                    }

                    Label { label: "Video in" }
                    Segments {
                        options: root._delays
                        current: CameraService.recordDelay
                        onChosen: id => CameraService.setOption("recordDelay", id)
                    }

                    Label { label: "Encoder" }
                    Segments {
                        options: [{ "id": "auto", "label": "Auto" }].concat(CameraService.encoders.map(e => ({ "id": e.id, "label": e.id === "x264" ? "x264" : e.id.toUpperCase(), "enabled": e.available })))
                        current: CameraService.encoder
                        onChosen: id => CameraService.setOption("encoder", id)
                    }

                    Label { label: "Sound" }
                    ChoiceList {
                        width: optionsGrid.width - optionsGrid.labelWidth - optionsGrid.columnSpacing
                        glyph: CameraService.audio === "" ? "󰍭" : "󰍬"
                        current: CameraService.audio
                        options: [{ "key": "", "text": Translation.tr("None") }, { "key": "default", "text": Translation.tr("The default microphone") }]
                            .concat(AudioService.inputs.map(i => ({ "key": i.name, "text": i.description })))
                        onChosen: key => CameraService.setOption("audio", key)
                    }
                }

                // ── The foot ──────────────────────────────────────────────────
                Item {
                    width: parent.width
                    height: 22
                    Row {
                        id: folders
                        anchors { left: parent.left; verticalCenter: parent.verticalCenter }
                        spacing: 4
                        Repeater {
                            model: [{ "kind": "photo", "glyph": "󰉏" }, { "kind": "video", "glyph": "󰕧" }]
                            delegate: Rectangle {
                                id: folder
                                required property var modelData
                                width: 30; height: 22
                                radius: Theme.rounding.button
                                color: folderArea.containsMouse ? Theme.widget.activeBackground : Theme.widget.hoverBackground
                                Text {
                                    anchors.centerIn: parent
                                    text: folder.modelData.glyph
                                    color: Theme.widget.textColor
                                    font.family: Theme.widget.fontFamily
                                    font.pixelSize: Theme.widget.fontSizeSmall
                                }
                                MouseArea {
                                    id: folderArea
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: CameraService.openFolder(folder.modelData.kind)
                                }
                            }
                        }
                    }
                    Text {
                        anchors { left: folders.right; leftMargin: 8; right: parent.right; verticalCenter: parent.verticalCenter }
                        horizontalAlignment: Text.AlignRight
                        text: root.lastPath !== "" ? "󰄬 " + root.lastPath.split("/").pop()
                                                   : (CameraService.camera ? CameraService.camera.width + "×" + CameraService.camera.height + " " + CameraService.camera.format.toUpperCase() : "")
                        color: lastArea.containsMouse && root.lastPath !== "" ? Theme.colors.primary : Theme.widget.textColorDim
                        font.family: Theme.widget.fontFamily
                        font.pixelSize: Theme.widget.fontSizeSmall - 1
                        font.underline: lastArea.containsMouse && root.lastPath !== ""
                        elide: Text.ElideLeft
                        MouseArea {
                            id: lastArea
                            anchors.fill: parent
                            hoverEnabled: true
                            enabled: root.lastPath !== ""
                            cursorShape: Qt.PointingHandCursor
                            onClicked: CameraService.openFile(root.lastPath)
                        }
                    }
                }
            }
        }
    }
}
