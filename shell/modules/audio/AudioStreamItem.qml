pragma ComponentBehavior: Bound

import QtQuick
import Quickshell

import qs.themes
import qs.services
import qs.widgets

// AudioStreamItem — one application playing or recording: its icon, its name and what it plays, its mute
// and its volume, and the output it plays on (the input it records from), which a click opens to move it
// to another.
//
// Props: stream ({id, application, binary, media, volume_pct, mute, output|input}), input (recording),
//        devices (the outputs, or the inputs, it may be moved to)
Item {
    id: root

    required property var stream
    property bool input: false
    property var  devices: []

    readonly property int  _volume: AudioService.volumeOf(root.stream.id, root.stream.volume_pct)
    readonly property int  _on: (root.input ? root.stream.input : root.stream.output) ?? -1

    readonly property string _icon: {
        for (const name of [root.stream.binary, (root.stream.application ?? "").toLowerCase()]) {
            const path = name ? Quickshell.iconPath(name, true) : ""
            if (path !== "")
                return path
        }
        return ""
    }

    // As glass has it (Theme.glass), a card sunk into the glass.
    readonly property real _pad: Theme.glass.enabled ? 14 : 8

    implicitWidth:  parent ? parent.width : 0
    implicitHeight: column.implicitHeight + root._pad * 2

    Rectangle {
        anchors.fill: parent
        visible: !Theme.glass.enabled
        radius: Theme.rounding.button
        color: Theme.widget.subtleBackground
    }
    Well {
        anchors.fill: parent
        visible: Theme.glass.enabled
        radius: 16
    }

    Column {
        id: column
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: root._pad }
        spacing: Theme.glass.enabled ? 12 : 8

        Item {
            width:  parent.width
            height: 32

            Item {
                id: icon
                anchors { left: parent.left; verticalCenter: parent.verticalCenter }
                width: 20; height: 20

                Image {
                    anchors.fill: parent
                    visible: root._icon !== ""
                    source: root._icon
                    sourceSize: Qt.size(40, 40)
                    smooth: true
                }
                Text {
                    anchors.centerIn: parent
                    visible: root._icon === ""
                    text: root.input ? "󰍬" : "󰎆"
                    color: Theme.widget.textColorDim
                    font.family:    Theme.widget.fontFamily
                    font.pixelSize: Theme.widget.fontSizeLarge
                }
            }

            Column {
                anchors { left: icon.right; leftMargin: 8; right: mute.left; rightMargin: 6; verticalCenter: parent.verticalCenter }
                spacing: 1

                Text {
                    width: parent.width
                    text: root.stream.application || root.stream.binary || "?"
                    color: Theme.widget.textColor
                    font.family:    Theme.widget.fontFamily
                    font.pixelSize: Theme.widget.fontSize
                    elide: Text.ElideRight
                }
                Text {
                    width: parent.width
                    visible: text !== ""
                    text: root.stream.media ?? ""
                    color: Theme.widget.textColorDim
                    font.family:    Theme.widget.fontFamily
                    font.pixelSize: Theme.widget.fontSizeSmall
                    elide: Text.ElideRight
                }
            }

            MuteButton {
                id: mute
                anchors { right: percent.left; rightMargin: 4; verticalCenter: parent.verticalCenter }
                muted: root.stream.mute
                input: root.input
                onToggled: AudioService.setMuteOf(root.stream.id, !root.stream.mute)
            }

            Text {
                id: percent
                anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                width: 40
                horizontalAlignment: Text.AlignRight
                text: root._volume + "%"
                color: root.stream.mute ? Theme.widget.textColorDim
                     : root._volume > 100 ? Theme.widget.colorWarn : Theme.widget.textColor
                font.family:    Theme.widget.fontFamily
                font.pixelSize: Theme.widget.fontSizeSmall
            }
        }

        VolumeSlider {
            width: parent.width
            value: root._volume
            muted: root.stream.mute
            max:   AudioService.maxVolume
            step:  AudioService.volumeStep
            onMoved: v => AudioService.setVolumeOf(root.stream.id, v)
        }

        LevelMeter {
            visible: AudioService.metering
            width:   parent.width
            level:   AudioService.levelOf(root.stream.id)
            muted:   root.stream.mute
        }

        // Where it plays, or records from: a click opens the others to move it.
        ChoiceList {
            width:   parent.width
            options: root.devices.map(d => ({ "key": d.id, "text": AudioGlyphs.device(d, root.input) + "  " + d.description }))
            current: root._on
            empty:   Translation.tr("Not connected")
            onChosen: key => AudioService.moveStream(root.stream.id, key)
        }
    }
}
