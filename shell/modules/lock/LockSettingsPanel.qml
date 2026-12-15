pragma ComponentBehavior: Bound

import QtQuick
import Qt.labs.folderlistmodel
import Quickshell

import qs.themes
import qs.services
import qs.widgets

// LockSettingsPanel — the choices of LockSettings: the picture behind the lock screen.
//
//   Wallpaper   the desktop's own, on each monitor the one of the desktop it shows, or one of the images of
//               LockSettings.wallpaperDir (~/Pictures/Wallpapers), shown as thumbnails; a click chooses.
//               The lock blurs and darkens whichever it is.
//   Preview     the lock screen as it would look, over the monitor, without locking (LockPreview).
FocusScope {
    id: root

    signal done()

    focus: true

    readonly property real preferredWidth: 760
    readonly property real preferredHeight: 560

    Keys.onPressed: event => {
        if (event.key === Qt.Key_Escape) {
            root.done()
            event.accepted = true
        }
    }

    readonly property string _sans: Theme.glass.enabled ? Theme.glass.sans : Theme.widget.fontFamily
    readonly property real _thumbWidth: 168
    readonly property real _thumbHeight: Math.round(root._thumbWidth * 9 / 16)  // as WallpaperChoice has it

    FolderListModel {
        id: images
        folder: "file://" + LockSettings.wallpaperDir
        nameFilters: ["*.jpg", "*.jpeg", "*.png", "*.webp", "*.JPG", "*.JPEG", "*.PNG", "*.WEBP"]
        showDirs: false
        sortField: FolderListModel.Name
    }

    // The lock screen as it would look, without locking.
    PillButton {
        id: previewButton
        anchors { top: parent.top; right: parent.right }
        glyph: "󰈈"
        text: "Preview"
        onClicked: LockPreview.open()
    }

    Column {
        id: head
        width: parent.width
        spacing: 4

        Text {
            height: previewButton.height
            verticalAlignment: Text.AlignVCenter
            text: Translation.tr("Wallpaper").toUpperCase()
            color: Theme.widget.textColorDim
            font.family: root._sans
            font.pixelSize: Theme.widget.fontSizeSmall
            font.bold: true
            font.letterSpacing: 0.8
        }
        Text {
            width: parent.width
            wrapMode: Text.WordWrap
            text: Translation.tr("The picture behind the lock, blurred and darkened: the desktop's own on each monitor, or one of the images in %1.")
                .arg(LockSettings.wallpaperDir.replace(Quickshell.env("HOME"), "~"))
            color: Theme.widget.textColorDim
            font.family: root._sans
            font.pixelSize: Theme.widget.fontSizeSmall + 1
        }
    }

    Flickable {
        id: scroller
        anchors { top: head.bottom; topMargin: 14; left: parent.left; right: parent.right; bottom: parent.bottom }
        contentHeight: grid.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        Flow {
            id: grid
            width: scroller.width
            spacing: 14

            WallpaperChoice {
                thumbWidth: root._thumbWidth
                sans: root._sans
                path: ""
                label: Translation.tr("The desktop's")
                glyph: "󰍹"
            }
            Repeater {
                model: images
                delegate: WallpaperChoice {
                    required property string filePath
                    required property string fileBaseName
                    thumbWidth: root._thumbWidth
                    sans: root._sans
                    path: filePath
                    label: fileBaseName
                }
            }
        }
    }

    Text {
        anchors { top: scroller.top; topMargin: root._thumbHeight + 60; horizontalCenter: parent.horizontalCenter }
        visible: images.status === FolderListModel.Ready && images.count === 0
        text: Translation.tr("No images in %1").arg(LockSettings.wallpaperDir)
        color: Theme.widget.textColorDim
        font.family: root._sans
        font.pixelSize: Theme.widget.fontSize
    }
}
