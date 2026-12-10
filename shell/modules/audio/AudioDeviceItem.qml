pragma ComponentBehavior: Bound

import QtQuick

import qs.themes
import qs.services
import qs.modules.common

// AudioDeviceItem — one output or input: what it is, its name, whether it is the default, its mute and
// its volume; with `showPorts`, the port it is on, which a click opens to the others. A click on the name
// makes it the default.
//
// Props: device ({id, description, bus, form, volume_pct, mute, default, ports, port}), input (false for an
//        output), showPorts
Item {
    id: root

    required property var device
    property bool input: false
    property bool showPorts: false

    readonly property bool _default: root.device.default === true
    readonly property int  _volume:  AudioService.volumeOf(root.device.id, root.device.volume_pct)

    implicitWidth:  parent ? parent.width : 0
    implicitHeight: column.implicitHeight + 16

    Rectangle {
        anchors.fill: parent
        radius: Theme.rounding.button
        color: root._default
            ? Qt.rgba(Theme.colors.primary.r, Theme.colors.primary.g, Theme.colors.primary.b, 0.12)
            : rowHover.containsMouse ? Theme.widget.hoverBackground : Theme.widget.subtleBackground

        Behavior on color { ColorAnimation { duration: Theme.animation.duration } }
    }

    MouseArea {
        id: rowHover
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.NoButton
    }

    Column {
        id: column
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 8 }
        spacing: 8

        Item {
            width:  parent.width
            height: 32

            // The glyph and the name: a click makes it the default.
            Item {
                id: identity
                anchors { left: parent.left; right: mute.left; rightMargin: 6; top: parent.top; bottom: parent.bottom }

                Text {
                    id: glyph
                    anchors { left: parent.left; verticalCenter: parent.verticalCenter }
                    width: 20
                    horizontalAlignment: Text.AlignHCenter
                    text: AudioGlyphs.device(root.device, root.input)
                    color: root._default ? Theme.colors.primary : Theme.widget.textColorDim
                    font.family:    Theme.widget.fontFamily
                    font.pixelSize: Theme.widget.fontSizeLarge
                }

                Column {
                    anchors { left: glyph.right; leftMargin: 8; right: parent.right; verticalCenter: parent.verticalCenter }
                    spacing: 1

                    Text {
                        width: parent.width
                        text: root.device.description
                        color: Theme.widget.textColor
                        font.family:    Theme.widget.fontFamily
                        font.pixelSize: Theme.widget.fontSize
                        elide: Text.ElideRight
                    }
                    Text {
                        width: parent.width
                        text: root._default ? Translation.tr("Default")
                            : pick.containsMouse ? Translation.tr("Set as default")
                            : AudioGlyphs.busName(root.device.bus)
                        color: root._default || pick.containsMouse ? Theme.colors.primary : Theme.widget.textColorDim
                        font.family:    Theme.widget.fontFamily
                        font.pixelSize: Theme.widget.fontSizeSmall
                        elide: Text.ElideRight
                    }
                }

                MouseArea {
                    id: pick
                    anchors.fill: parent
                    hoverEnabled: true
                    enabled: !root._default
                    cursorShape: Qt.PointingHandCursor
                    onClicked: AudioService.setDefault(root.device.id)
                }
            }

            MuteButton {
                id: mute
                anchors { right: percent.left; rightMargin: 4; verticalCenter: parent.verticalCenter }
                muted: root.device.mute
                input: root.input
                onToggled: AudioService.setMuteOf(root.device.id, !root.device.mute)
            }

            Text {
                id: percent
                anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                width: 40
                horizontalAlignment: Text.AlignRight
                text: root._volume + "%"
                color: root.device.mute ? Theme.widget.textColorDim
                     : root._volume > 100 ? Theme.widget.colorWarn : Theme.widget.textColor
                font.family:    Theme.widget.fontFamily
                font.pixelSize: Theme.widget.fontSizeSmall
            }
        }

        VolumeSlider {
            width: parent.width
            value: root._volume
            muted: root.device.mute
            max:   AudioService.maxVolume
            step:  AudioService.volumeStep
            onMoved: v => AudioService.setVolumeOf(root.device.id, v)
        }

        LevelMeter {
            visible: AudioService.metering
            width:   parent.width
            level:   AudioService.levelOf(root.device.id)
            muted:   root.device.mute
        }

        ChoiceList {
            visible: root.showPorts && (root.device.ports ?? []).length > 0
            width:   parent.width
            label:   "Port"
            options: (root.device.ports ?? []).map(p => ({ "key": p.index, "text": p.description, "available": p.available }))
            current: root.device.port ?? null
            onChosen: key => AudioService.setPort(root.device.id, key)
        }
    }
}
