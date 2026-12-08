pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell

import qs.themes
import qs.services
import qs.containers
import qs.modules.common

// MediaBubble — the player at hand, in a speech bubble (BubblePanel) whose tip points at the bar's media
// chip: opened by a click on it, or `qs ipc call media bubble`.
//
//   the track        its picture, its title, its artists and album, and the player that plays it
//   where it is      a bar a click or a drag takes elsewhere in the track, with the time and the length
//   the controls     previous, play or pause, next; the player's own volume, where it has one
//   the players      one pill each, when there are several: a click makes it the one the rest acts on
//
// Space plays or pauses; ← and → go back and on by ten seconds; Esc closes. Everything goes through
// MediaService.
Singleton {
    id: root

    readonly property bool opened: bubble.opened

    function open(anchor: Item): void { bubble.open(anchor) }
    function close(): void { bubble.close() }

    property var chips: []
    function register(chip: Item): void { root.chips = root.chips.concat([chip]) }
    function unregister(chip: Item): void { root.chips = root.chips.filter(c => c !== chip) }
    function openOn(screenName: string): string {
        if (bubble.opened) {
            bubble.close()
            return "closed"
        }
        const chip = root.chips.find(c => c._resolvedScreen?.name === screenName) ?? root.chips[0]
        if (!chip || !chip.visible)
            return "no media chip in the bar"
        bubble.open(chip)
        return "opened"
    }

    function clock(s: real): string {
        s = Math.max(0, Math.floor(s))
        const h = Math.floor(s / 3600), m = Math.floor(s / 60) % 60, r = s % 60
        const mm = (h > 0 && m < 10 ? "0" : "") + m
        return (h > 0 ? h + ":" : "") + mm + ":" + (r < 10 ? "0" : "") + r
    }

    component Glyph: Rectangle {
        id: g
        property string glyph
        property bool enabledHere: true
        property real size: 30
        signal activated()
        width: size; height: size
        radius: size / 2
        color: area.containsMouse && g.enabledHere ? Theme.widget.activeBackground : Theme.widget.hoverBackground
        opacity: g.enabledHere ? 1 : 0.35
        Text {
            anchors.centerIn: parent
            text: g.glyph
            color: Theme.widget.textColor
            font.family: Theme.widget.fontFamily
            font.pixelSize: g.size * 0.5
        }
        MouseArea {
            id: area
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: g.enabledHere ? Qt.PointingHandCursor : Qt.ArrowCursor
            onClicked: if (g.enabledHere) g.activated()
        }
    }

    BubblePanel {
        id: bubble
        panelId:   "media-bubble"
        bodyWidth: 360

        onOpenedChanged: if (bubble.opened) keys.forceActiveFocus()

        FocusScope {
            id: keys
            width: parent.width
            implicitHeight: body.implicitHeight
            height: body.implicitHeight
            focus: true

            readonly property var p: MediaService.player

            Keys.onPressed: event => {
                if (event.key === Qt.Key_Escape) bubble.close()
                else if (event.key === Qt.Key_Space) MediaService.playPause("")
                else if (event.key === Qt.Key_Left) MediaService.seekBy(-10)
                else if (event.key === Qt.Key_Right) MediaService.seekBy(10)
                else return
                event.accepted = true
            }

            Column {
                id: body
                width: parent.width
                spacing: 10

                Text {
                    visible: keys.p === null
                    width: parent.width
                    text: Translation.tr("Nothing is playing")
                    color: Theme.widget.textColorDim
                    font.family: Theme.widget.fontFamily
                    font.pixelSize: Theme.widget.fontSize
                    horizontalAlignment: Text.AlignHCenter
                }

                // ── The track ─────────────────────────────────────────────────
                Row {
                    visible: keys.p !== null
                    width: parent.width
                    spacing: 12

                    Rectangle {
                        id: cover
                        width: 84; height: 84
                        radius: Theme.rounding.button
                        color: Theme.widget.subtleBackground
                        clip: true
                        Text {
                            anchors.centerIn: parent
                            visible: art.status !== Image.Ready
                            text: "󰝚"
                            color: Theme.widget.textColorDim
                            font.family: Theme.widget.fontFamily
                            font.pixelSize: 34
                        }
                        Image {
                            id: art
                            anchors.fill: parent
                            source: MediaService.art
                            fillMode: Image.PreserveAspectCrop
                            asynchronous: true
                            cache: false
                            sourceSize { width: 168; height: 168 }
                            visible: status === Image.Ready
                        }
                    }

                    Column {
                        width: parent.width - cover.width - parent.spacing
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 3
                        Text {
                            width: parent.width
                            text: MediaService.title || (keys.p ? keys.p.identity : "")
                            color: Theme.widget.textColor
                            font.family: Theme.widget.fontFamily
                            font.pixelSize: Theme.widget.fontSize
                            font.bold: true
                            elide: Text.ElideRight
                            maximumLineCount: 2
                            wrapMode: Text.Wrap
                        }
                        Text {
                            width: parent.width
                            visible: text !== ""
                            text: MediaService.artist
                            color: Theme.widget.textColor
                            font.family: Theme.widget.fontFamily
                            font.pixelSize: Theme.widget.fontSizeSmall
                            elide: Text.ElideRight
                        }
                        Text {
                            width: parent.width
                            visible: text !== ""
                            text: keys.p && keys.p.album ? keys.p.album : ""
                            color: Theme.widget.textColorDim
                            font.family: Theme.widget.fontFamily
                            font.pixelSize: Theme.widget.fontSizeSmall
                            elide: Text.ElideRight
                        }
                        Text {
                            width: parent.width
                            text: keys.p ? "󰐹 " + keys.p.identity : ""
                            color: Theme.widget.textColorDim
                            font.family: Theme.widget.fontFamily
                            font.pixelSize: Theme.widget.fontSizeSmall - 1
                            elide: Text.ElideRight
                        }
                    }
                }

                // ── Where it is ───────────────────────────────────────────────
                Column {
                    visible: keys.p !== null && MediaService.length > 0
                    width: parent.width
                    spacing: 3

                    Item {
                        id: track
                        width: parent.width
                        height: 12
                        readonly property bool seekable: keys.p !== null && keys.p.can_seek
                        property real dragged: -1
                        readonly property real share: dragged >= 0 ? dragged
                            : MediaService.length > 0 ? MediaService.position / MediaService.length : 0
                        Rectangle {
                            anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter }
                            height: 4
                            radius: 2
                            color: Theme.widget.subtleBackground
                            Rectangle {
                                width: parent.width * Math.max(0, Math.min(1, track.share))
                                height: parent.height
                                radius: 2
                                color: Theme.colors.primary
                            }
                        }
                        Rectangle {
                            visible: track.seekable && (seekArea.containsMouse || track.dragged >= 0)
                            x: parent.width * Math.max(0, Math.min(1, track.share)) - width / 2
                            anchors.verticalCenter: parent.verticalCenter
                            width: 10; height: 10; radius: 5
                            color: Theme.colors.primary
                        }
                        MouseArea {
                            id: seekArea
                            anchors.fill: parent
                            enabled: track.seekable
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onPressed: mouse => track.dragged = Math.max(0, Math.min(1, mouse.x / width))
                            onPositionChanged: mouse => { if (pressed) track.dragged = Math.max(0, Math.min(1, mouse.x / width)) }
                            onReleased: {
                                MediaService.seekTo(track.dragged * MediaService.length)
                                track.dragged = -1
                            }
                        }
                    }
                    Item {
                        width: parent.width
                        height: now.implicitHeight
                        DimText { id: now; anchors.left: parent.left; text: root.clock(track.dragged >= 0 ? track.dragged * MediaService.length : MediaService.position) }
                        DimText { anchors.right: parent.right; text: root.clock(MediaService.length) }
                    }
                }

                // ── The controls ──────────────────────────────────────────────
                Row {
                    visible: keys.p !== null
                    anchors.horizontalCenter: parent.horizontalCenter
                    spacing: 14
                    Glyph {
                        anchors.verticalCenter: parent.verticalCenter
                        glyph: "󰒮"
                        enabledHere: keys.p !== null && keys.p.can_go_previous
                        onActivated: MediaService.previous("")
                    }
                    Glyph {
                        size: 42
                        glyph: MediaService.playing ? "󰏤" : "󰐊"
                        enabledHere: keys.p !== null && (keys.p.can_play || keys.p.can_pause)
                        onActivated: MediaService.playPause("")
                    }
                    Glyph {
                        anchors.verticalCenter: parent.verticalCenter
                        glyph: "󰒭"
                        enabledHere: keys.p !== null && keys.p.can_go_next
                        onActivated: MediaService.next("")
                    }
                }

                // ── The player's volume ───────────────────────────────────────
                Item {
                    id: vol
                    visible: keys.p !== null && keys.p.volume !== null && keys.p.volume !== undefined && keys.p.can_control
                    width: parent.width
                    height: 16
                    property real dragged: -1
                    readonly property real share: dragged >= 0 ? dragged : (keys.p && keys.p.volume ? Math.min(1, keys.p.volume) : 0)
                    Text {
                        id: volGlyph
                        anchors { left: parent.left; verticalCenter: parent.verticalCenter }
                        text: vol.share === 0 ? "󰖁" : vol.share < 0.5 ? "󰖀" : "󰕾"
                        color: Theme.widget.textColorDim
                        font.family: Theme.widget.fontFamily
                        font.pixelSize: Theme.widget.fontSizeSmall
                    }
                    Rectangle {
                        id: volBar
                        anchors { left: volGlyph.right; leftMargin: 8; right: volText.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
                        height: 4
                        radius: 2
                        color: Theme.widget.subtleBackground
                        Rectangle {
                            width: parent.width * vol.share
                            height: parent.height
                            radius: 2
                            color: Theme.widget.textColorDim
                        }
                        MouseArea {
                            anchors { fill: parent; topMargin: -6; bottomMargin: -6 }
                            cursorShape: Qt.PointingHandCursor
                            onPressed: mouse => vol.dragged = Math.max(0, Math.min(1, mouse.x / width))
                            onPositionChanged: mouse => { if (pressed) vol.dragged = Math.max(0, Math.min(1, mouse.x / width)) }
                            onReleased: {
                                MediaService.setVolume(vol.dragged)
                                vol.dragged = -1
                            }
                        }
                    }
                    DimText {
                        id: volText
                        anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                        width: 32
                        horizontalAlignment: Text.AlignRight
                        text: Math.round(vol.share * 100) + "%"
                    }
                }

                // ── The players ───────────────────────────────────────────────
                Flow {
                    visible: MediaService.players.length > 1
                    width: parent.width
                    spacing: 6
                    Repeater {
                        model: MediaService.players
                        delegate: Rectangle {
                            id: pill
                            required property var modelData
                            readonly property bool current: keys.p !== null && keys.p.id === pill.modelData.id
                            width: pillText.implicitWidth + 16
                            height: 22
                            radius: 11
                            color: pill.current ? Theme.widget.activeBackground : pillArea.containsMouse ? Theme.widget.hoverBackground : Theme.widget.subtleBackground
                            Text {
                                id: pillText
                                anchors.centerIn: parent
                                text: (pill.modelData.status === "Playing" ? "󰐊 " : pill.modelData.status === "Paused" ? "󰏤 " : "󰓛 ") + pill.modelData.identity
                                color: Theme.widget.textColor
                                font.family: Theme.widget.fontFamily
                                font.pixelSize: Theme.widget.fontSizeSmall - 1
                            }
                            MouseArea {
                                id: pillArea
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: MediaService.choose(pill.modelData.id)
                            }
                        }
                    }
                }

                Text {
                    visible: MediaService.lastError !== ""
                    width: parent.width
                    text: MediaService.lastError
                    color: Theme.widget.colorCritical
                    font.family: Theme.widget.fontFamily
                    font.pixelSize: Theme.widget.fontSizeSmall - 1
                    wrapMode: Text.Wrap
                }
            }
        }
    }
}
