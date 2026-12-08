pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell

import qs.themes
import qs.services
import qs.containers
import qs.modules.common

// ScreenBubble — a still or a recording of the screen, in a speech bubble (BubblePanel) whose tip points at
// the bar's screen chip: opened by a click on it, or `qs ipc call screen bubble`.
//
//   what             this screen (the chip's), an area drawn, or every screen
//   take, record     a still, or a recording started — or stopped —, each after its delay; the bubble
//                    closes first, so it is never in the picture
//   the options      the delays, the still on the clipboard, drawn on before it is kept (ScreenEditor),
//                    the sound played in a recording; all kept
//   the foot         the folders, and the last file made, which a click opens
//
// Space takes a still; R starts or stops a recording; Esc closes. A recording goes on with the bubble shut:
// the chip in the bar shows its time, and a click on it stops it. Everything goes through ScreenService.
Singleton {
    id: root

    readonly property bool opened: bubble.opened

    function open(anchor: Item): void { bubble.open(anchor) }
    function close(): void { bubble.close() }

    property var chips: []
    function register(chip: Item): void { root.chips = root.chips.concat([chip]) }
    function unregister(chip: Item): void { root.chips = root.chips.filter(c => c !== chip) }
    function chipOn(screenName: string): Item {
        return root.chips.find(c => c._resolvedScreen?.name === screenName) ?? root.chips[0] ?? null
    }
    function openOn(screenName: string): string {
        if (bubble.opened) {
            bubble.close()
            return "closed"
        }
        const chip = root.chipOn(screenName)
        if (!chip)
            return "no screen chip in the bar"
        bubble.open(chip)
        return "opened"
    }

    // The screen the bubble was opened on: the still of "this screen".
    function screenName(): string {
        const a = bubble.anchorItem
        return a && a._resolvedScreen ? a._resolvedScreen.name : ""
    }

    function clock(s: int): string {
        const m = Math.floor(s / 60), r = s % 60
        return (m < 10 ? "0" : "") + m + ":" + (r < 10 ? "0" : "") + r
    }

    function take(): void {
        const name = root.screenName()
        bubble.close()
        ScreenService.shot(name)
    }
    function record(): void {
        if (ScreenService.recordingNow) {
            ScreenService.stopRecording()
            return
        }
        if (!ScreenService.canRecord)
            return
        const name = root.screenName()
        bubble.close()
        ScreenService.startRecording(name)
    }

    component Label: Text {
        property string label
        width: 70
        text: Translation.tr(label)
        color: Theme.widget.textColorDim
        font.family: Theme.widget.fontFamily
        font.pixelSize: Theme.widget.fontSizeSmall - 1
        elide: Text.ElideRight
    }

    component Action: Rectangle {
        id: act
        property string glyph
        property string label
        property bool danger: false
        property bool enabledHere: true
        signal activated()
        height: 40
        radius: Theme.rounding.button
        color: !act.enabledHere ? Theme.widget.subtleBackground
             : act.danger ? Qt.rgba(Theme.widget.colorCritical.r, Theme.widget.colorCritical.g, Theme.widget.colorCritical.b, actArea.containsMouse ? 0.3 : 0.18)
             : actArea.containsMouse ? Theme.widget.activeBackground : Theme.widget.hoverBackground
        opacity: act.enabledHere ? 1 : 0.5
        Row {
            anchors.centerIn: parent
            spacing: 8
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: act.glyph
                color: act.danger ? Theme.widget.colorCritical : Theme.widget.textColor
                font.family: Theme.widget.fontFamily
                font.pixelSize: Theme.widget.fontSize + 2
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: act.label
                color: Theme.widget.textColor
                font.family: Theme.widget.fontFamily
                font.pixelSize: Theme.widget.fontSizeSmall
            }
        }
        MouseArea {
            id: actArea
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: act.enabledHere ? Qt.PointingHandCursor : Qt.ArrowCursor
            onClicked: if (act.enabledHere) act.activated()
        }
    }

    readonly property var _delays: [0, 3, 5, 10].map(n => ({ "id": n, "label": n === 0 ? "0" : n + "s" }))

    BubblePanel {
        id: bubble
        panelId:   "screen-bubble"
        bodyWidth: 330

        onOpenedChanged: if (bubble.opened) keys.forceActiveFocus()

        FocusScope {
            id: keys
            width: parent.width
            implicitHeight: body.implicitHeight
            height: body.implicitHeight
            focus: true

            Keys.onPressed: event => {
                if (event.key === Qt.Key_Escape) bubble.close()
                else if (event.key === Qt.Key_Space) root.take()
                else if (event.key === Qt.Key_R) root.record()
                else return
                event.accepted = true
            }

            Column {
                id: body
                width: parent.width
                spacing: 10

                // ── What ──────────────────────────────────────────────────────
                Segments {
                    anchors.horizontalCenter: parent.horizontalCenter
                    options: [
                        { "id": "screen", "label": "󰍹  " + Translation.tr("This screen") },
                        { "id": "area", "label": "󰩭  " + Translation.tr("An area") },
                        { "id": "all", "label": "󰍺  " + Translation.tr("Every screen") }
                    ]
                    current: ScreenService.target
                    onChosen: id => ScreenService.setOption("target", id)
                }

                // ── Take, record ──────────────────────────────────────────────
                Row {
                    width: parent.width
                    spacing: 8
                    Action {
                        width: (parent.width - parent.spacing) / 2
                        glyph: "󰹑"
                        label: Translation.tr("Still")
                        enabledHere: !ScreenService.busy && !ScreenService.recordingNow
                        onActivated: root.take()
                    }
                    Action {
                        width: (parent.width - parent.spacing) / 2
                        glyph: ScreenService.recordingNow ? "󰓛" : "󰑊"
                        label: ScreenService.recordingNow ? root.clock(ScreenService.recordSeconds) : Translation.tr("Record")
                        danger: ScreenService.recordingNow
                        enabledHere: ScreenService.recordingNow || (ScreenService.canRecord && !ScreenService.busy)
                        onActivated: root.record()
                    }
                }

                Text {
                    visible: !ScreenService.canRecord && ScreenService.ready
                    width: parent.width
                    text: Translation.tr("Install wf-recorder to record the screen")
                    color: Theme.widget.textColorDim
                    font.family: Theme.widget.fontFamily
                    font.pixelSize: Theme.widget.fontSizeSmall - 1
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.Wrap
                }

                Text {
                    visible: ScreenService.lastError !== ""
                    width: parent.width
                    text: ScreenService.lastError
                    color: Theme.widget.colorCritical
                    font.family: Theme.widget.fontFamily
                    font.pixelSize: Theme.widget.fontSizeSmall - 1
                    wrapMode: Text.Wrap
                }

                // ── The options ───────────────────────────────────────────────
                Grid {
                    id: options
                    width: parent.width
                    columns: 2
                    columnSpacing: 8
                    rowSpacing: 4
                    verticalItemAlignment: Grid.AlignVCenter

                    Label { label: "Still in" }
                    Segments {
                        options: root._delays
                        current: ScreenService.shotDelay
                        onChosen: id => ScreenService.setOption("shotDelay", id)
                    }

                    Label { label: "Video in" }
                    Segments {
                        options: root._delays
                        current: ScreenService.recordDelay
                        onChosen: id => ScreenService.setOption("recordDelay", id)
                    }

                    Label { label: "Clipboard" }
                    Segments {
                        options: [{ "id": true, "label": "Copy the still" }, { "id": false, "label": "No" }]
                        current: ScreenService.copy
                        onChosen: id => ScreenService.setOption("copy", id)
                    }

                    Label { label: "Draw on it" }
                    Segments {
                        options: [{ "id": true, "label": "Yes" }, { "id": false, "label": "No" }]
                        current: ScreenService.edit
                        onChosen: id => ScreenService.setOption("edit", id)
                    }

                    Label { label: "Sound" }
                    Segments {
                        options: [{ "id": false, "label": "None" }, { "id": true, "label": "What plays", "enabled": ScreenService.canRecord }]
                        current: ScreenService.audio
                        onChosen: id => ScreenService.setOption("audio", id)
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
                            model: [{ "kind": "shot", "glyph": "󰉏" }, { "kind": "recording", "glyph": "󰕧" }]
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
                                    onClicked: ScreenService.openFolder(folder.modelData.kind)
                                }
                            }
                        }
                    }
                    Text {
                        anchors { left: folders.right; leftMargin: 8; right: parent.right; verticalCenter: parent.verticalCenter }
                        horizontalAlignment: Text.AlignRight
                        text: ScreenService.lastPath !== "" ? "󰄬 " + ScreenService.lastPath.split("/").pop() : ""
                        color: lastArea.containsMouse ? Theme.colors.primary : Theme.widget.textColorDim
                        font.family: Theme.widget.fontFamily
                        font.pixelSize: Theme.widget.fontSizeSmall - 1
                        font.underline: lastArea.containsMouse
                        elide: Text.ElideLeft
                        MouseArea {
                            id: lastArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: ScreenService.openFile(ScreenService.lastPath)
                        }
                    }
                }
            }
        }
    }
}
