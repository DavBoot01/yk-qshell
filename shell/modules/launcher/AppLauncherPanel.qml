pragma ComponentBehavior: Bound

import QtQuick

import qs.themes
import qs.services

// AppLauncherPanel — the launcher's content, shown by CenterOverlay.
//
// A search field over a grid of the session's applications (AppLauncher).
// The field has the keyboard as soon as the panel opens:
//   typing         filters the grid, best match first
//   ← → ↑ ↓        move the selection through the grid
//   Enter          starts the selected application
//   Esc            closes the panel
// A click on an application starts it. Starting one closes the panel.
FocusScope {
    id: root
    focus: true

    readonly property var results: AppLauncher.search(search.text)
    readonly property int _columns: Math.max(1, Theme.launcher.columns)

    function _start(entry): void {
        AppLauncher.run(entry)
        PanelManager.close()
    }

    // ── Search ────────────────────────────────────────────────────────────────
    Rectangle {
        id: field
        anchors { top: parent.top; left: parent.left; right: parent.right }
        height: Theme.launcher.searchHeight
        radius: height / 2
        color:  Theme.launcher.searchBackground
        border.color: search.activeFocus ? Theme.colors.primary : "transparent"
        border.width: 1

        Text {
            id: glyph
            anchors { left: parent.left; leftMargin: 16; verticalCenter: parent.verticalCenter }
            text:  "󰍉"
            color: Theme.widget.textColorDim
            font.family:    Theme.widget.fontFamily
            font.pixelSize: Theme.widget.fontSizeLarge
        }

        TextInput {
            id: search
            anchors {
                left: glyph.right; leftMargin: 10
                right: parent.right; rightMargin: 16
                verticalCenter: parent.verticalCenter
            }
            focus: true
            clip:  true
            color: Theme.widget.textColor
            selectionColor: Theme.widget.activeBackground
            font.family:    Theme.widget.fontFamily
            font.pixelSize: Theme.widget.fontSizeLarge

            onTextChanged: grid.currentIndex = 0

            Keys.onPressed: event => {
                switch (event.key) {
                case Qt.Key_Left:
                    // The caret keeps ← and → while there is text to move through.
                    if (search.text !== "") return
                    grid.moveCurrentIndexLeft(); break
                case Qt.Key_Right:
                    if (search.text !== "") return
                    grid.moveCurrentIndexRight(); break
                case Qt.Key_Up:
                    grid.moveCurrentIndexUp(); break
                case Qt.Key_Down:
                    grid.moveCurrentIndexDown(); break
                case Qt.Key_Tab:
                    grid.moveCurrentIndexRight(); break
                case Qt.Key_Backtab:
                    grid.moveCurrentIndexLeft(); break
                case Qt.Key_Return:
                case Qt.Key_Enter:
                    if (grid.currentIndex >= 0 && grid.currentIndex < root.results.length)
                        root._start(root.results[grid.currentIndex])
                    break
                case Qt.Key_Escape:
                    PanelManager.close(); break
                default:
                    return
                }
                event.accepted = true
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                visible: search.text === ""
                text:    Translation.tr("Search applications")
                color:   Theme.widget.textColorDim
                font:    search.font
            }
        }
    }

    // ── Grid ──────────────────────────────────────────────────────────────────
    GridView {
        id: grid
        anchors {
            top: field.bottom; topMargin: 16
            left: parent.left; right: parent.right; bottom: parent.bottom
        }
        clip: true
        model: root.results
        cellWidth:  Math.floor(width / root._columns)
        cellHeight: Theme.launcher.cellHeight
        keyNavigationWraps: false
        boundsBehavior: Flickable.StopAtBounds
        highlightFollowsCurrentItem: true
        highlightMoveDuration: Theme.animation.duration
        currentIndex: 0

        highlight: Rectangle {
            radius: Theme.rounding.button * 2
            color:  Theme.widget.activeBackground
        }

        delegate: Item {
            id: cell
            required property var modelData
            required property int index

            width:  grid.cellWidth
            height: grid.cellHeight

            Rectangle {
                anchors.fill:    parent
                anchors.margins: 4
                radius:  Theme.rounding.button * 2
                color:   Theme.widget.hoverBackground
                visible: hover.containsMouse && grid.currentIndex !== cell.index
            }

            Column {
                anchors.centerIn: parent
                width:   parent.width - 16
                spacing: 8

                Item {
                    anchors.horizontalCenter: parent.horizontalCenter
                    width:  Theme.launcher.iconSize
                    height: Theme.launcher.iconSize

                    readonly property string _source: AppLauncher.iconOf(cell.modelData)

                    Image {
                        id: icon
                        anchors.fill: parent
                        visible:  parent._source !== "" && status === Image.Ready
                        sourceSize.width:  Theme.launcher.iconSize * 2
                        sourceSize.height: Theme.launcher.iconSize * 2
                        source:   parent._source
                        fillMode: Image.PreserveAspectFit
                        asynchronous: true
                        smooth: true
                    }

                    // No icon to show: the name's initial on a tile.
                    Rectangle {
                        anchors.fill: parent
                        visible: !icon.visible
                        radius:  Theme.rounding.button * 2
                        color:   Theme.widget.activeBackground
                        Text {
                            anchors.centerIn: parent
                            text:  cell.modelData.name.charAt(0).toUpperCase()
                            color: Theme.widget.textColor
                            font.family:    Theme.widget.fontFamily
                            font.pixelSize: Theme.launcher.iconSize / 2
                            font.bold:      true
                        }
                    }
                }

                Text {
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    text:  cell.modelData.name
                    color: Theme.widget.textColor
                    font.family:    Theme.widget.fontFamily
                    font.pixelSize: Theme.widget.fontSizeSmall
                    wrapMode:       Text.Wrap
                    maximumLineCount: 2
                    elide:          Text.ElideRight
                }
            }

            MouseArea {
                id: hover
                anchors.fill: parent
                hoverEnabled: true
                cursorShape:  Qt.PointingHandCursor
                onClicked:    root._start(cell.modelData)
            }
        }
    }

    Text {
        anchors.centerIn: grid
        visible: root.results.length === 0
        text:    Translation.tr("No application matches")
        color:   Theme.widget.textColorDim
        font.family:    Theme.widget.fontFamily
        font.pixelSize: Theme.widget.fontSize
    }
}
