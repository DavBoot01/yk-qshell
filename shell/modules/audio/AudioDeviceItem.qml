pragma ComponentBehavior: Bound

import QtQuick

import qs.themes
import qs.services
import qs.widgets

// AudioDeviceItem — one output or input: what it is, its name, whether it is the default, its mute and
// its volume; with `showPorts`, the port it is on, which a click opens to the others. A click on the name
// makes it the default.
//
// As glass has it (Theme.glass), a card: the default tinted and rimmed with the accent, the others sunk into
// the glass; the glyph in a box, the volume larger.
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

    readonly property bool _glass: Theme.glass.enabled
    readonly property real _pad: root._glass ? 14 : 8
    readonly property color _accent: Theme.colors.primary

    implicitWidth:  parent ? parent.width : 0
    implicitHeight: column.implicitHeight + root._pad * 2

    Well {
        anchors.fill: parent
        visible: root._glass && !root._default
        radius: 16
    }
    Rectangle {
        anchors.fill: parent
        radius: root._glass ? 16 : Theme.rounding.button
        border.width: root._glass && root._default ? 1 : 0
        border.color: Qt.rgba(root._accent.r, root._accent.g, root._accent.b, 0.30)
        color: root._default
            ? Qt.rgba(root._accent.r, root._accent.g, root._accent.b, root._glass ? 0.10 : 0.12)
            : rowHover.containsMouse ? Theme.widget.hoverBackground
            : root._glass ? "transparent" : Theme.widget.subtleBackground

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
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: root._pad }
        spacing: root._glass ? 12 : 8

        Item {
            width:  parent.width
            height: root._glass ? 38 : 32

            // The glyph and the name: a click makes it the default.
            Item {
                id: identity
                anchors { left: parent.left; right: mute.left; rightMargin: 6; top: parent.top; bottom: parent.bottom }

                Rectangle {
                    id: glyph
                    anchors { left: parent.left; verticalCenter: parent.verticalCenter }
                    width: root._glass ? 38 : 20
                    height: root._glass ? 38 : glyphText.implicitHeight
                    radius: 11
                    // Glass: the box, the accent's for the default, cyan's for the others.
                    color: !root._glass ? "transparent"
                         : root._default ? Qt.rgba(root._accent.r, root._accent.g, root._accent.b, 0.20)
                         : Qt.rgba(Theme.glass.cyan.r, Theme.glass.cyan.g, Theme.glass.cyan.b, 0.12)
                    Text {
                        id: glyphText
                        anchors.centerIn: parent
                        text: AudioGlyphs.device(root.device, root.input)
                        color: root._glass ? (root._default ? Qt.lighter(root._accent, 1.25) : Theme.glass.cyan)
                             : root._default ? Theme.colors.primary : Theme.widget.textColorDim
                        font.family:    Theme.widget.fontFamily
                        font.pixelSize: Theme.widget.fontSizeLarge
                    }
                }

                Column {
                    anchors { left: glyph.right; leftMargin: root._glass ? 12 : 8; right: parent.right; verticalCenter: parent.verticalCenter }
                    spacing: 1

                    Text {
                        width: parent.width
                        text: root.device.description
                        color: Theme.widget.textColor
                        font.family:    root._glass ? Theme.glass.sans : Theme.widget.fontFamily
                        font.pixelSize: Theme.widget.fontSize
                        font.weight:    root._glass ? Font.DemiBold : Font.Normal
                        elide: Text.ElideRight
                    }
                    Text {
                        width: parent.width
                        text: root._default ? (root._glass ? "● " : "") + Translation.tr("Default")
                            : pick.containsMouse ? Translation.tr("Set as default")
                            : AudioGlyphs.busName(root.device.bus)
                        color: root._default || pick.containsMouse
                            ? (root._glass ? Qt.lighter(root._accent, 1.25) : Theme.colors.primary) : Theme.widget.textColorDim
                        font.family:    Theme.widget.fontFamily
                        font.pixelSize: Theme.widget.fontSizeSmall
                        font.bold:      root._glass && root._default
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
                width: root._glass ? 48 : 40
                horizontalAlignment: Text.AlignRight
                text: root._volume + "%"
                color: root.device.mute ? Theme.widget.textColorDim
                     : root._volume > 100 ? Theme.widget.colorWarn : Theme.widget.textColor
                font.family:    root._glass ? Theme.glass.mono : Theme.widget.fontFamily
                font.pixelSize: root._glass ? 15 : Theme.widget.fontSizeSmall
                font.bold:      root._glass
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
