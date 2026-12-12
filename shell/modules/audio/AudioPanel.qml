pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls.Basic as QC

import qs.themes
import qs.services
import qs.widgets

// AudioPanel — the audio page of the right panel, as a mixer: three views, picked at the top.
//
//   Output        every output, with its volume and mute; a click on one makes it the default
//   Input         every input, the same
//   Applications  every application playing, then every one recording: its volume, its mute, and the
//                 output (input) it is on, which it may be moved from
//
// Everything comes from AudioService; the devices and the applications flow while this page is open.
// The whole of it — ports, the cards' profiles — is the mixer's, a button away, on the view that matches.
// As glass has it (Theme.glass), the views are ViewTabs in their tray.
Item {
    id: root

    // Its panel's page shown, the panel open (PageStack tells it): the service flows meanwhile.
    property bool shown: false
    Binding {
        target: AudioService
        property: "pageShown"
        value: true
        when: root.shown
        restoreMode: Binding.RestoreBindingOrValue
    }

    implicitWidth:  parent ? parent.width  : 0
    implicitHeight: parent ? parent.height : 0

    // The height the page needs, for the panel to fit it: the list whole.
    readonly property real preferredHeight: scroll.y + list.implicitHeight

    // "output" | "input" | "apps"
    property string view: "output"

    readonly property int _apps: AudioService.playing.length + AudioService.recording.length

    // ── Header: the views, and pavucontrol ────────────────────────────────────
    ViewTabs {
        anchors { top: parent.top; left: parent.left }
        visible: Theme.glass.enabled
        views: [
            { "id": "output", "icon": "󰓃", "label": "Output" },
            { "id": "input",  "icon": "󰍬", "label": "Input" },
            { "id": "apps",   "icon": "󰎆", "label": "Applications", "count": root._apps }
        ]
        current: root.view
        onChosen: id => root.view = id
    }

    Row {
        id: header
        anchors { top: parent.top; left: parent.left; right: parent.right }
        height: Theme.glass.enabled ? 40 : 30
        visible: !Theme.glass.enabled
        spacing: 4

        Repeater {
            model: [
                { "id": "output", "icon": "󰓃", "label": "Output" },
                { "id": "input",  "icon": "󰍬", "label": "Input" },
                { "id": "apps",   "icon": "󰎆", "label": "Applications" }
            ]
            delegate: Rectangle {
                id: tab
                required property var modelData
                readonly property bool _active: root.view === modelData.id

                height: header.height
                width:  tabRow.implicitWidth + 18
                radius: Theme.rounding.button
                color: _active ? Theme.widget.activeBackground
                     : tabHover.containsMouse ? Theme.widget.hoverBackground : "transparent"

                Behavior on width { NumberAnimation { duration: Theme.animation.duration; easing.type: Easing.OutCubic } }
                Behavior on color { ColorAnimation  { duration: Theme.animation.duration } }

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
                        visible: tab._active
                        text: Translation.tr(tab.modelData.label)
                              + (tab.modelData.id === "apps" && root._apps > 0 ? " · " + root._apps : "")
                        color: Theme.widget.textColor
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
                    onClicked: root.view = tab.modelData.id
                }
            }
        }
    }

    Rectangle {
        anchors { right: parent.right; verticalCenter: header.verticalCenter }
        width: Theme.glass.enabled ? 36 : 30
        height: Theme.glass.enabled ? 36 : header.height
        radius: Theme.glass.enabled ? 11 : Theme.rounding.button
        color: moreHover.containsMouse ? Theme.widget.hoverBackground : "transparent"
        Text {
            anchors.centerIn: parent
            text: "󰒓"
            color: Theme.widget.textColorDim
            font.family:    Theme.widget.fontFamily
            font.pixelSize: Theme.widget.fontSize
        }
        MouseArea {
            id: moreHover
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: Mixer.open(Mixer.focusedScreen(),
                                  root.view === "input" ? "inputs" : root.view === "apps" ? "playback" : "outputs")
        }
    }

    // ── Error banner ──────────────────────────────────────────────────────────
    Rectangle {
        id: errorBanner
        anchors { top: header.bottom; left: parent.left; right: parent.right }
        anchors.topMargin: visible ? 8 : 0
        readonly property string message: !AudioService.ready && !AudioService.loading
            ? Translation.tr("No audio device") : AudioService.lastError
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
        anchors.topMargin: 8
        clip: true
        QC.ScrollBar.vertical.policy: QC.ScrollBar.AsNeeded
        QC.ScrollBar.horizontal.policy: QC.ScrollBar.AlwaysOff

        Column {
            id: list
            width: scroll.availableWidth
            spacing: Theme.glass.enabled ? 10 : 6

            // Outputs, or inputs
            Repeater {
                model: root.view === "output" ? AudioService.outputs
                     : root.view === "input"  ? AudioService.inputs : []
                delegate: AudioDeviceItem {
                    required property var modelData
                    width:  list.width
                    device: modelData
                    input:  root.view === "input"
                }
            }

            Text {
                visible: root.view === "apps" && AudioService.playing.length > 0
                width: list.width
                text: Translation.tr("Playing")
                color: Theme.widget.textColorDim
                font.family:    Theme.widget.fontFamily
                font.pixelSize: Theme.widget.fontSizeSmall
                topPadding: 4
            }
            Repeater {
                model: root.view === "apps" ? AudioService.playing : []
                delegate: AudioStreamItem {
                    required property var modelData
                    width:   list.width
                    stream:  modelData
                    devices: AudioService.outputs
                }
            }

            Text {
                visible: root.view === "apps" && AudioService.recording.length > 0
                width: list.width
                text: Translation.tr("Recording")
                color: Theme.widget.textColorDim
                font.family:    Theme.widget.fontFamily
                font.pixelSize: Theme.widget.fontSizeSmall
                topPadding: 4
            }
            Repeater {
                model: root.view === "apps" ? AudioService.recording : []
                delegate: AudioStreamItem {
                    required property var modelData
                    width:   list.width
                    stream:  modelData
                    input:   true
                    devices: AudioService.inputs
                }
            }

            Text {
                visible: root.view === "output" ? AudioService.outputs.length === 0
                       : root.view === "input"  ? AudioService.inputs.length === 0
                       : root._apps === 0
                width: list.width
                horizontalAlignment: Text.AlignHCenter
                text: root.view === "output" ? Translation.tr("No output")
                    : root.view === "input"  ? Translation.tr("No input")
                    : Translation.tr("No application is playing or recording")
                color: Theme.widget.textColorDim
                font.family:    Theme.widget.fontFamily
                font.pixelSize: Theme.widget.fontSize
                wrapMode: Text.WordWrap
                topPadding: 16
                bottomPadding: 16
            }
        }
    }
}
