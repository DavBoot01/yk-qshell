pragma ComponentBehavior: Bound

import QtQuick
import Quickshell

import qs.themes
import qs.services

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
    readonly property var  _device: root.devices.find(d => d.id === root._on) ?? null
    property bool _choosing: false

    readonly property string _icon: {
        for (const name of [root.stream.binary, (root.stream.application ?? "").toLowerCase()]) {
            const path = name ? Quickshell.iconPath(name, true) : ""
            if (path !== "")
                return path
        }
        return ""
    }

    implicitWidth:  parent ? parent.width : 0
    implicitHeight: column.implicitHeight + 16

    Rectangle {
        anchors.fill: parent
        radius: Theme.rounding.button
        color: Theme.widget.subtleBackground
    }

    Column {
        id: column
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 8 }
        spacing: 8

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

        // Where it plays, or records from: a click opens the others to move it.
        Rectangle {
            width:  parent.width
            height: 26
            radius: Theme.rounding.button
            color: chooser.containsMouse || root._choosing ? Theme.widget.hoverBackground : "transparent"

            Text {
                anchors { left: parent.left; leftMargin: 6; right: chevron.left; rightMargin: 6; verticalCenter: parent.verticalCenter }
                text: (root._device ? AudioGlyphs.device(root._device, root.input) + "  " + root._device.description
                                    : Translation.tr("Not connected"))
                color: Theme.widget.textColorDim
                font.family:    Theme.widget.fontFamily
                font.pixelSize: Theme.widget.fontSizeSmall
                elide: Text.ElideRight
            }
            Text {
                id: chevron
                anchors { right: parent.right; rightMargin: 6; verticalCenter: parent.verticalCenter }
                visible: root.devices.length > 1
                text: root._choosing ? "󰅃" : "󰅀"
                color: Theme.widget.textColorDim
                font.family:    Theme.widget.fontFamily
                font.pixelSize: Theme.widget.fontSizeSmall
            }
            MouseArea {
                id: chooser
                anchors.fill: parent
                hoverEnabled: true
                enabled: root.devices.length > 1
                cursorShape: Qt.PointingHandCursor
                onClicked: root._choosing = !root._choosing
            }
        }

        Column {
            visible: root._choosing
            width: parent.width
            spacing: 2

            Repeater {
                model: root._choosing ? root.devices.filter(d => d.id !== root._on) : []
                delegate: Rectangle {
                    id: option
                    required property var modelData
                    width:  parent ? parent.width : 0
                    height: 26
                    radius: Theme.rounding.button
                    color: optionHover.containsMouse ? Theme.widget.activeBackground : "transparent"

                    Text {
                        anchors { left: parent.left; leftMargin: 18; right: parent.right; rightMargin: 6; verticalCenter: parent.verticalCenter }
                        text: AudioGlyphs.device(option.modelData, root.input) + "  " + option.modelData.description
                        color: Theme.widget.textColor
                        font.family:    Theme.widget.fontFamily
                        font.pixelSize: Theme.widget.fontSizeSmall
                        elide: Text.ElideRight
                    }
                    MouseArea {
                        id: optionHover
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            AudioService.moveStream(root.stream.id, option.modelData.id)
                            root._choosing = false
                        }
                    }
                }
            }
        }
    }
}
