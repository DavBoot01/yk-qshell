pragma ComponentBehavior: Bound

import QtQuick

import qs.themes
import qs.services

// AppLauncherPanel — every application, the launcher's second face (Launcher,
// contentId "apps"), shown by CenterOverlay. Typing in the favourites opens it,
// its field holding what was typed (Launcher.handOver).
//
// A search field over a grid of the session's applications (AppLauncher).
// The field has the keyboard as soon as the panel opens:
//   typing         filters the grid, best match first
//   ← → ↑ ↓        move the selection through the grid
//   Enter          starts the selected application
//   Backspace      in the empty field, back to the favourites
//   Esc            closes the panel
// A click on an application starts it. Starting one closes the panel.
// A right click opens its menu, which pins it to the favourites or unpins it.
//
// What the field starts with turns the grid into a list (LauncherTools): = or a sum, the calculator; :
// emoji; / files under the home folder; > the shell's actions. ↑ ↓ move through it, Enter does the one
// selected.
FocusScope {
    id: root

    // Done here (a choice made, an action that leaves): whoever shows it closes it.
    signal done()
    focus: true

    readonly property string mode: LauncherTools.mode(search.text)
    readonly property var results: mode === "" ? AppLauncher.search(search.text) : []
    // The list a prefix makes; files come later, from the Plugin.
    property var _files: []
    readonly property var tools: mode === "calc" ? LauncherTools.calcItems(search.text)
        : mode === "emoji" ? LauncherTools.emojiItems(search.text)
        : mode === "actions" ? LauncherTools.actionItems(search.text)
        : mode === "files" ? _files : []

    Connections {
        target: Launcher
        function onQueried(query: string): void {
            search.text = query
            search.cursorPosition = query.length
            Launcher.handOver = ""
        }
    }

    Timer {
        id: filesLook
        interval: 300
        onTriggered: {
            const asked = search.text
            LauncherTools.fileItems(asked, items => {
                if (search.text === asked)
                    root._files = items
            })
        }
    }
    readonly property int _columns: Math.max(1, Theme.launcher.columns)

    function _start(entry): void {
        AppLauncher.run(entry)
        root.done()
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

            onTextChanged: {
                grid.currentIndex = 0
                tools.currentIndex = 0
                // The mode from the text itself: the binding on it may not have caught up yet.
                if (LauncherTools.mode(search.text) === "files")
                    filesLook.restart()
                else
                    root._files = []
            }

            // What was typed in the favourites, to go on from.
            Component.onCompleted: {
                search.text = Launcher.handOver
                search.cursorPosition = search.text.length
                Launcher.handOver = ""
            }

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
                    if (root.mode !== "") tools.decrementCurrentIndex()
                    else grid.moveCurrentIndexUp()
                    break
                case Qt.Key_Down:
                    if (root.mode !== "") tools.incrementCurrentIndex()
                    else grid.moveCurrentIndexDown()
                    break
                case Qt.Key_Tab:
                    grid.moveCurrentIndexRight(); break
                case Qt.Key_Backtab:
                    grid.moveCurrentIndexLeft(); break
                case Qt.Key_Return:
                case Qt.Key_Enter:
                    if (root.mode !== "") {
                        if (tools.currentIndex >= 0 && tools.currentIndex < root.tools.length)
                            LauncherTools.run(root.tools[tools.currentIndex])
                        break
                    }
                    if (grid.currentIndex >= 0 && grid.currentIndex < root.results.length)
                        root._start(root.results[grid.currentIndex])
                    break
                case Qt.Key_Backspace:
                    if (search.text !== "") return
                    menu.close()
                    Launcher.showFavorites()
                    break
                case Qt.Key_Escape:
                    // An open menu closes first.
                    if (menu.opened) menu.close()
                    else root.done()
                    break
                default:
                    return
                }
                event.accepted = true
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                visible: search.text === ""
                text:    Translation.tr("Search applications  ·  = calculate  : emoji  / files  > actions")
                color:   Theme.widget.textColorDim
                font:    search.font
            }
        }
    }

    // ── Grid ──────────────────────────────────────────────────────────────────
    GridView {
        id: grid
        visible: root.mode === ""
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

        delegate: AppTile {
            id: tile
            required property var modelData
            required property int index

            entry:    tile.modelData
            selected: grid.currentIndex === tile.index
            width:    grid.cellWidth
            height:   grid.cellHeight

            onActivated: root._start(tile.modelData)
            onMenuRequested: (x, y) => menu.openAt(tile.modelData, tile.mapToItem(menu, x, y))
        }
    }

    // ── The list a prefix makes ───────────────────────────────────────────────
    Text {
        id: toolsHint
        visible: root.mode !== ""
        anchors { top: field.bottom; topMargin: 10; left: parent.left; leftMargin: 16 }
        text: LauncherTools.hint(root.mode)
        color: Theme.widget.textColorDim
        font.family: Theme.widget.fontFamily
        font.pixelSize: Theme.widget.fontSizeSmall
    }

    ListView {
        id: tools
        visible: root.mode !== ""
        anchors {
            top: toolsHint.bottom; topMargin: 8
            left: parent.left; right: parent.right; bottom: parent.bottom
        }
        clip: true
        model: root.tools
        currentIndex: 0
        spacing: 2
        boundsBehavior: Flickable.StopAtBounds
        highlightMoveDuration: Theme.animation.duration
        highlight: Rectangle {
            radius: Theme.rounding.button * 2
            color:  Theme.widget.activeBackground
        }

        delegate: Item {
            id: tool
            required property var modelData
            required property int index
            width: tools.width
            height: 44

            Text {
                id: toolGlyph
                anchors { left: parent.left; leftMargin: 16; verticalCenter: parent.verticalCenter }
                width: 30
                horizontalAlignment: Text.AlignHCenter
                text: tool.modelData.glyph
                color: Theme.colors.primary
                font.family: tool.modelData.emoji ? "Noto Color Emoji" : Theme.widget.fontFamily
                font.pixelSize: tool.modelData.emoji ? 22 : Theme.widget.fontSizeLarge
            }
            Column {
                anchors { left: toolGlyph.right; leftMargin: 12; right: parent.right; rightMargin: 16; verticalCenter: parent.verticalCenter }
                Text {
                    width: parent.width
                    elide: Text.ElideRight
                    text: tool.modelData.title
                    color: Theme.widget.textColor
                    font.family: Theme.widget.fontFamily
                    font.pixelSize: Theme.widget.fontSize
                    font.bold: root.mode === "calc"
                }
                Text {
                    width: parent.width
                    visible: text !== ""
                    elide: Text.ElideMiddle
                    text: tool.modelData.line
                    color: Theme.widget.textColorDim
                    font.family: Theme.widget.fontFamily
                    font.pixelSize: Theme.widget.fontSizeSmall
                }
            }
            MouseArea {
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onEntered: tools.currentIndex = tool.index
                onClicked: LauncherTools.run(tool.modelData)
            }
        }
    }

    Text {
        anchors.centerIn: tools
        visible: root.mode !== "" && root.tools.length === 0
        text: root.mode === "calc" ? Translation.tr("Not a sum yet")
            : root.mode === "files" ? (filesLook.running ? Translation.tr("Looking…") : Translation.tr("No file matches"))
            : Translation.tr("Nothing matches")
        color: Theme.widget.textColorDim
        font.family: Theme.widget.fontFamily
        font.pixelSize: Theme.widget.fontSize
    }

    Text {
        anchors.centerIn: grid
        visible: root.mode === "" && root.results.length === 0
        text:    Translation.tr("No application matches")
        color:   Theme.widget.textColorDim
        font.family:    Theme.widget.fontFamily
        font.pixelSize: Theme.widget.fontSize
    }

    AppMenu {
        id: menu
        anchors.fill: parent
    }
}
