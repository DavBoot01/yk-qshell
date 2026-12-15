pragma ComponentBehavior: Bound

import QtQuick

import qs.themes
import qs.services

// WallpaperChoice — one picture the lock screen may show (LockSettingsPanel): a thumbnail of `path`, or
// `glyph` where there is no path, and its name below; ringed when it is LockSettings.wallpaper. A click
// chooses it.
Item {
    id: choice

    property string path: ""
    property string label: ""
    property string glyph: ""
    property real thumbWidth: 168
    property string sans: Theme.widget.fontFamily

    readonly property real thumbHeight: Math.round(choice.thumbWidth * 9 / 16)
    readonly property bool chosen: LockSettings.wallpaper === choice.path

    width: choice.thumbWidth
    height: choice.thumbHeight + 24

    Rectangle {
        id: frame
        width: parent.width
        height: choice.thumbHeight
        radius: 10
        color: Theme.widget.subtleBackground
        border.width: choice.chosen ? 3 : (pick.hovered ? 1 : 0)
        border.color: choice.chosen ? Theme.colors.primary : Theme.colors.outline
        clip: true

        Image {
            anchors { fill: parent; margins: choice.chosen ? 3 : 0 }
            visible: choice.path !== ""
            source: choice.path !== "" ? "file://" + choice.path : ""
            // Decoded small: a wallpaper is large, the thumbnail is not.
            sourceSize: Qt.size(choice.thumbWidth * 2, choice.thumbHeight * 2)
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
        }
        Text {
            anchors.centerIn: parent
            visible: choice.glyph !== ""
            text: choice.glyph
            color: choice.chosen ? Theme.colors.primary : Theme.widget.textColorDim
            font.family: Theme.widget.fontFamily
            font.pixelSize: 30
        }
    }
    Text {
        anchors { top: frame.bottom; topMargin: 5; left: parent.left; right: parent.right }
        horizontalAlignment: Text.AlignHCenter
        elide: Text.ElideMiddle
        text: choice.label
        color: choice.chosen ? Theme.widget.textColor : Theme.widget.textColorDim
        font.family: choice.sans
        font.pixelSize: Theme.widget.fontSizeSmall
        font.bold: choice.chosen
    }

    HoverHandler { id: pick; cursorShape: Qt.PointingHandCursor }
    TapHandler { onTapped: LockSettings.setWallpaper(choice.path) }
}
