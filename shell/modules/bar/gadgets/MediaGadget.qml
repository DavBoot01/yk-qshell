pragma ComponentBehavior: Bound

import QtQuick

import qs.themes
import qs.services
import qs.containers
import qs.modules.media

// MediaGadget — the player at hand: whether it plays, and its track; a click, the bubble with its
// picture, its place in the track and its controls; a middle click plays or pauses
BarChip {
    id: mediaChip
    takesClick:  true
    onClicked:   MediaBubble.open(mediaChip)
    Component.onCompleted:   MediaBubble.register(mediaChip)
    Component.onDestruction: MediaBubble.unregister(mediaChip)
    content: Component {
        Row {
            spacing: 5
            TapHandler {
                acceptedButtons: Qt.MiddleButton
                onTapped: MediaService.playPause("")
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: MediaService.playing ? "󰐊" : "󰏤"
                color: MediaService.playing ? Theme.colors.primary : Theme.widget.textColorDim
                font.family:    Theme.widget.fontFamily
                font.pixelSize: Theme.widget.fontSize
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                width: Math.min(implicitWidth, 180)
                text: MediaService.title !== "" ? MediaService.title
                    : MediaService.player ? MediaService.player.identity : ""
                color: MediaService.playing ? Theme.widget.textColor : Theme.widget.textColorDim
                elide: Text.ElideRight
                font.family:    Theme.widget.fontFamily
                font.pixelSize: Theme.widget.fontSizeSmall
            }
        }
    }
}
