pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls.Basic as QC

import qs.themes
import qs.services
import qs.modules.bluetooth
import qs.modules.camera

// MixerPanel — the whole of the audio, in the middle of the screen (Mixer, contentId "mixer"), in the five
// views a mixer has:
//
//   Playback        every application playing: its volume, its mute, the output it plays on
//   Recording       every application recording: the same, from an input
//   Output devices  every output: its volume, its mute, its port; a click on its name makes it the default
//   Input devices   every input: the same
//   Configuration   every card, and the profile it runs
//
// Everything comes from AudioService, from the Plugin audio; the cards, devices and applications flow while
// the mixer is open. Tab and Shift+Tab, or 1 to 5, turn the view; Esc closes.
FocusScope {
    id: root
    focus: true

    readonly property real preferredWidth: 700
    readonly property real preferredHeight: Math.max(360, Math.min(680,
        scroll.y + list.implicitHeight + 4))

    readonly property var _views: [
        { "id": "playback",  "icon": "󰎆", "label": "Playback",       "count": AudioService.playing.length },
        { "id": "recording", "icon": "󰑊", "label": "Recording",      "count": AudioService.recording.length },
        { "id": "outputs",   "icon": "󰓃", "label": "Output devices", "count": AudioService.outputs.length },
        { "id": "inputs",    "icon": "󰍬", "label": "Input devices",  "count": AudioService.inputs.length },
        { "id": "cards",     "icon": "󰒓", "label": "Configuration",  "count": AudioService.cards.length }
    ]

    // The view shown, kept from one opening to the next.
    readonly property string view: Mixer.view

    function _turn(by: int): void {
        const i = root._views.findIndex(v => v.id === root.view)
        Mixer.view = root._views[(i + by + root._views.length) % root._views.length].id
    }

    Keys.onPressed: event => {
        if (event.key === Qt.Key_Tab) { root._turn(1); event.accepted = true }
        else if (event.key === Qt.Key_Backtab) { root._turn(-1); event.accepted = true }
        else if (event.key >= Qt.Key_1 && event.key <= Qt.Key_5) {
            Mixer.view = root._views[event.key - Qt.Key_1].id
            event.accepted = true
        }
    }

    // ── Header: the views ─────────────────────────────────────────────────────
    Row {
        id: header
        anchors { top: parent.top; horizontalCenter: parent.horizontalCenter; horizontalCenterOffset: -(cameraButton.width + 8) / 2 }
        height: 34
        spacing: 4

        Repeater {
            model: root._views
            delegate: Rectangle {
                id: tab
                required property var modelData
                readonly property bool _active: root.view === modelData.id

                height: header.height
                width:  tabRow.implicitWidth + 22
                radius: height / 2
                color: _active ? Theme.widget.activeBackground
                     : tabHover.containsMouse ? Theme.widget.hoverBackground : "transparent"

                Behavior on color { ColorAnimation { duration: Theme.animation.duration } }

                Row {
                    id: tabRow
                    anchors.centerIn: parent
                    spacing: 6
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: tab.modelData.icon
                        color: tab._active ? Theme.colors.primary : Theme.widget.textColorDim
                        font.family:    Theme.widget.fontFamily
                        font.pixelSize: Theme.widget.fontSize
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: Translation.tr(tab.modelData.label)
                        color: tab._active ? Theme.widget.textColor : Theme.widget.textColorDim
                        font.family:    Theme.widget.fontFamily
                        font.pixelSize: Theme.widget.fontSizeSmall
                        font.bold: tab._active
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: tab.modelData.count > 0 && (tab.modelData.id === "playback" || tab.modelData.id === "recording")
                        text: tab.modelData.count
                        color: Theme.colors.primary
                        font.family:    Theme.widget.fontFamily
                        font.pixelSize: Theme.widget.fontSizeSmall
                        font.bold: true
                    }
                }

                MouseArea {
                    id: tabHover
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Mixer.view = tab.modelData.id
                }
            }
        }
    }

    // The camera, to see oneself before a call.
    PillButton {
        id: cameraButton
        anchors { verticalCenter: header.verticalCenter; right: parent.right }
        glyph: "󰄀"
        onClicked: CameraMenu.open(CameraMenu.focusedScreen())
    }

    // ── Error banner ──────────────────────────────────────────────────────────
    Rectangle {
        id: errorBanner
        anchors { top: header.bottom; left: parent.left; right: parent.right }
        anchors.topMargin: visible ? 10 : 0
        readonly property string message: AudioService.error !== "" ? AudioService.error : AudioService.lastError
        visible: message !== ""
        height: visible ? 30 : 0
        radius: Theme.rounding.button
        color: Qt.rgba(Theme.widget.colorCritical.r, Theme.widget.colorCritical.g, Theme.widget.colorCritical.b, 0.15)
        Text {
            anchors { left: parent.left; leftMargin: 10; verticalCenter: parent.verticalCenter }
            width: parent.width - 16
            text: "󰀨  " + errorBanner.message
            color: Theme.widget.colorCritical
            font.family:    Theme.widget.fontFamily
            font.pixelSize: Theme.widget.fontSizeSmall
            elide: Text.ElideRight
        }
    }

    // ── The view ──────────────────────────────────────────────────────────────
    QC.ScrollView {
        id: scroll
        anchors { top: errorBanner.bottom; left: parent.left; right: parent.right; bottom: parent.bottom }
        anchors.topMargin: 12
        clip: true
        QC.ScrollBar.vertical.policy: QC.ScrollBar.AsNeeded
        QC.ScrollBar.horizontal.policy: QC.ScrollBar.AlwaysOff

        Column {
            id: list
            width: scroll.availableWidth
            spacing: 8

            Repeater {
                model: root.view === "playback" ? AudioService.playing
                     : root.view === "recording" ? AudioService.recording : []
                delegate: AudioStreamItem {
                    required property var modelData
                    width:   list.width
                    stream:  modelData
                    input:   root.view === "recording"
                    devices: root.view === "recording" ? AudioService.inputs : AudioService.outputs
                }
            }

            Repeater {
                model: root.view === "outputs" ? AudioService.outputs
                     : root.view === "inputs"  ? AudioService.inputs : []
                delegate: AudioDeviceItem {
                    required property var modelData
                    width:     list.width
                    device:    modelData
                    input:     root.view === "inputs"
                    showPorts: true
                }
            }

            Repeater {
                model: root.view === "cards" ? AudioService.cards : []
                delegate: AudioCardItem {
                    required property var modelData
                    width: list.width
                    card:  modelData
                }
            }

            Text {
                readonly property var _shown: root._views.find(v => v.id === root.view)
                visible: _shown ? _shown.count === 0 : false
                width: list.width
                horizontalAlignment: Text.AlignHCenter
                text: root.view === "playback"  ? Translation.tr("No application is playing")
                    : root.view === "recording" ? Translation.tr("No application is recording")
                    : root.view === "outputs"   ? Translation.tr("No output")
                    : root.view === "inputs"    ? Translation.tr("No input")
                    : Translation.tr("No card")
                color: Theme.widget.textColorDim
                font.family:    Theme.widget.fontFamily
                font.pixelSize: Theme.widget.fontSize
                topPadding: 40
            }
        }
    }
}
