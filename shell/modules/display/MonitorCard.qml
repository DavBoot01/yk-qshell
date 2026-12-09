pragma ComponentBehavior: Bound

import QtQuick

import qs.themes
import qs.services
import qs.modules.common
import qs.modules.audio
import qs.modules.bluetooth

// MonitorCard — one monitor of the display manager: its name, what it is, its mode, scale and place; a
// click opens it to its mode, scale, rotation and variable refresh, turning it off and on, and putting it
// to sleep. Every change is a monitor rule given to Hyprland (DisplayService.setMonitor), which lasts until
// the configuration is read again or a monitor profile applied.
Rectangle {
    id: card

    required property var monitor
    property bool expanded: false
    signal toggled()

    readonly property var m: monitor
    readonly property bool _off: !!m.disabled

    implicitHeight: column.implicitHeight + 20
    radius: Theme.rounding.card ?? 12
    color: expanded ? Theme.widget.activeBackground : hover.containsMouse ? Theme.widget.hoverBackground ?? Theme.widget.subtleBackground : Theme.widget.subtleBackground
    border.width: m.focused ? 1 : 0
    border.color: Theme.colors.primary

    readonly property var _modes: {
        const seen = []
        for (const x of (card.m.modes ?? []))
            if (!seen.includes(x))
                seen.push(x)
        return seen.map(x => ({ "key": x, "text": x.replace("@", " @ ") + " Hz", "available": true }))
    }

    MouseArea {
        id: hover
        anchors { left: parent.left; right: parent.right; top: parent.top }
        height: head.height + 20
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: card.toggled()
    }

    Column {
        id: column
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 10 }
        spacing: 10

        Row {
            id: head
            width: parent.width
            spacing: 10
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: card.m.name.startsWith("eDP") ? "󰌢" : "󰍹"
                color: card._off ? Theme.widget.textColorDim : Theme.colors.primary
                font.family: Theme.widget.fontFamily
                font.pixelSize: 22
            }
            Column {
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width - 40
                Text {
                    width: parent.width
                    elide: Text.ElideRight
                    text: card.m.name + "  ·  " + (card.m.description || [card.m.make, card.m.model].filter(s => s).join(" "))
                    color: Theme.widget.textColor
                    font.family: Theme.widget.fontFamily
                    font.pixelSize: Theme.widget.fontSize
                    font.bold: true
                }
                Text {
                    width: parent.width
                    elide: Text.ElideRight
                    text: card._off ? Translation.tr("Off")
                        : card.m.width + "×" + card.m.height + " @ " + Number(card.m.refresh).toFixed(2) + " Hz  ·  "
                          + Translation.tr("scale") + " " + card.m.scale + "  ·  " + card.m.x + ", " + card.m.y
                          + (card.m.power === false ? "  ·  " + Translation.tr("asleep") : "")
                          + (card.m.focused ? "  ·  " + Translation.tr("focused") : "")
                    color: Theme.widget.textColorDim
                    font.family: Theme.widget.fontFamily
                    font.pixelSize: Theme.widget.fontSizeSmall
                }
            }
        }

        Column {
            visible: card.expanded
            width: parent.width
            spacing: 10

            ChoiceList {
                visible: !card._off && card._modes.length > 0
                width: parent.width
                label: "Mode"
                options: card._modes
                current: card.m.mode
                onChosen: key => DisplayService.setMonitor(card.m.name, { "mode": key })
            }

            Row {
                visible: !card._off
                spacing: 10
                DimText { anchors.verticalCenter: parent.verticalCenter; text: Translation.tr("Scale"); width: 80 }
                Segments {
                    options: [1, 1.25, 1.5, 1.75, 2].map(s => ({ "id": s, "label": String(s) }))
                    current: card.m.scale
                    onChosen: id => DisplayService.setMonitor(card.m.name, { "scale": id })
                }
            }
            Row {
                visible: !card._off
                spacing: 10
                DimText { anchors.verticalCenter: parent.verticalCenter; text: Translation.tr("Rotation"); width: 80 }
                Segments {
                    options: [{ "id": 0, "label": "Normal" }, { "id": 1, "label": "90°" }, { "id": 2, "label": "180°" }, { "id": 3, "label": "270°" }]
                    current: card.m.transform
                    onChosen: id => DisplayService.setMonitor(card.m.name, { "transform": id })
                }
            }
            Row {
                visible: !card._off
                spacing: 10
                DimText { anchors.verticalCenter: parent.verticalCenter; text: Translation.tr("Adaptive sync"); width: 80 }
                Segments {
                    options: [{ "id": 0, "label": "Off" }, { "id": 1, "label": "On" }, { "id": 2, "label": "Fullscreen" }]
                    current: card.m.vrr === true ? 1 : card.m.vrr === false ? 0 : card.m.vrr
                    onChosen: id => DisplayService.setMonitor(card.m.name, { "vrr": id })
                }
            }

            Flow {
                width: parent.width
                spacing: 6
                PillButton {
                    glyph: card._off ? "󰍹" : "󰶐"
                    text: card._off ? "Turn on" : "Turn off"
                    danger: !card._off
                    enabled: card._off || DisplayService.monitors.filter(x => !x.disabled).length > 1
                    onClicked: card._off
                        ? DisplayService.setMonitor(card.m.name, { "mode": "preferred", "position": "auto", "scale": 1 })
                        : DisplayService.setMonitor(card.m.name, { "disabled": true })
                }
                PillButton {
                    visible: !card._off
                    glyph: card.m.power === false ? "󰖨" : "󰒲"
                    text: card.m.power === false ? "Wake" : "Sleep"
                    onClicked: DisplayService.power(card.m.power === false, card.m.name)
                }
            }
        }
    }
}
