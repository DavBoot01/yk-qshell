pragma ComponentBehavior: Bound

import QtQuick

import qs.themes
import qs.services
import qs.modules.common

// AudioCardItem — one card in the mixer's configuration: what it is, its name, and the profile it runs,
// which a click opens to the others — duplex or output only, stereo or surround, a headset's playback or
// its headset mode, or off.
//
// Props: card ({id, description, bus, profiles, profile})
Item {
    id: root

    required property var card

    implicitWidth:  parent ? parent.width : 0
    implicitHeight: column.implicitHeight + 16

    readonly property bool _off: (root.card.profiles ?? []).find(p => p.index === root.card.profile)?.name === "off"

    Rectangle {
        anchors.fill: parent
        radius: Theme.rounding.button
        color: Theme.widget.subtleBackground
    }

    Column {
        id: column
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 8 }
        spacing: 6

        Item {
            width:  parent.width
            height: 32

            Text {
                id: glyph
                anchors { left: parent.left; verticalCenter: parent.verticalCenter }
                width: 20
                horizontalAlignment: Text.AlignHCenter
                text: AudioGlyphs.card(root.card)
                color: root._off ? Theme.widget.textColorDim : Theme.colors.primary
                font.family:    Theme.widget.fontFamily
                font.pixelSize: Theme.widget.fontSizeLarge
            }

            Column {
                anchors { left: glyph.right; leftMargin: 8; right: parent.right; verticalCenter: parent.verticalCenter }
                spacing: 1

                Text {
                    width: parent.width
                    text: root.card.description
                    color: root._off ? Theme.widget.textColorDim : Theme.widget.textColor
                    font.family:    Theme.widget.fontFamily
                    font.pixelSize: Theme.widget.fontSize
                    elide: Text.ElideRight
                }
                Text {
                    width: parent.width
                    text: AudioGlyphs.busName(root.card.bus)
                    color: Theme.widget.textColorDim
                    font.family:    Theme.widget.fontFamily
                    font.pixelSize: Theme.widget.fontSizeSmall
                    elide: Text.ElideRight
                }
            }
        }

        ChoiceList {
            width:   parent.width
            label:   "Profile"
            options: (root.card.profiles ?? []).map(p => ({ "key": p.index, "text": p.description, "available": p.available }))
            current: root.card.profile ?? null
            onChosen: key => AudioService.setProfile(root.card.id, key)
        }
    }
}
