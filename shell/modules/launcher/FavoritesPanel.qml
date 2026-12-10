pragma ComponentBehavior: Bound

import QtQuick

import qs.themes
import qs.services

// FavoritesPanel — the launcher's first face (Launcher, contentId "favorites"),
// shown by CenterOverlay.
//
// The applications pinned, in the order they were pinned, then the most used
// (AppLauncher.favorites), at most Theme.launcher.favoritesColumns ×
// favoritesRows of them. The panel is as large as what it shows.
//   typing         goes on in every application (AppLauncherPanel), with what was typed
//   Tab            every application
//   ← → ↑ ↓        move the selection
//   Enter          starts the selected application
//   Esc            closes the panel (an open menu first)
// A click on an application starts it, and closes the panel; a right click
// opens its menu, which pins it or unpins it. Applications are pinned from the
// launcher's menu too.
FocusScope {
    id: root

    // Done here (a choice made, an action that leaves): whoever shows it closes it.
    signal done()
    focus: true

    readonly property int _columns: Math.max(1, Theme.launcher.favoritesColumns)
    readonly property int _limit:   root._columns * Math.max(1, Theme.launcher.favoritesRows)
    readonly property var apps:     AppLauncher.favorites(root._limit)
    readonly property int _rows:    Math.max(1, Math.ceil(root.apps.length / root._columns))

    // CenterOverlay's size for this content.
    readonly property real preferredWidth:  root._columns * Theme.launcher.favoritesCellWidth
    readonly property real preferredHeight: title.height + 12
        + (root.apps.length > 0 ? root._rows * Theme.launcher.cellHeight : Theme.launcher.cellHeight)
        + 8 + all.height

    function _start(entry): void {
        AppLauncher.run(entry)
        root.done()
    }

    Keys.onPressed: event => {
        // A character typed starts the search, in every application.
        const typed = event.text
        if (typed.length === 1 && typed >= " " && typed !== "\x7f"
                && !(event.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier))) {
            menu.close()
            Launcher.showAll(typed)
            event.accepted = true
            return
        }
        switch (event.key) {
        case Qt.Key_Tab:
            menu.close()
            Launcher.showAll("")
            break
        case Qt.Key_Left:
            grid.moveCurrentIndexLeft(); break
        case Qt.Key_Right:
            grid.moveCurrentIndexRight(); break
        case Qt.Key_Up:
            grid.moveCurrentIndexUp(); break
        case Qt.Key_Down:
            grid.moveCurrentIndexDown(); break
        case Qt.Key_Return:
        case Qt.Key_Enter:
            if (grid.currentIndex >= 0 && grid.currentIndex < root.apps.length)
                root._start(root.apps[grid.currentIndex])
            break
        case Qt.Key_Escape:
            if (menu.opened) menu.close()
            else root.done()
            break
        default:
            return
        }
        event.accepted = true
    }

    Text {
        id: title
        anchors { top: parent.top; left: parent.left; leftMargin: 8 }
        text:  Translation.tr("Favorites")
        color: Theme.widget.textColorDim
        font.family:    Theme.widget.fontFamily
        font.pixelSize: Theme.widget.fontSize
        font.bold:      true
    }

    GridView {
        id: grid
        anchors {
            top: title.bottom; topMargin: 12
            left: parent.left; right: parent.right; bottom: all.top; bottomMargin: 8
        }
        interactive: false
        model: root.apps
        cellWidth:  Math.floor(width / root._columns)
        cellHeight: Theme.launcher.cellHeight
        keyNavigationWraps: false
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

    Text {
        anchors.centerIn: grid
        width: grid.width - 32
        visible: root.apps.length === 0
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.Wrap
        text:    Translation.tr("Nothing here yet: type to search every application, and pin one with a right click")
        color:   Theme.widget.textColorDim
        font.family:    Theme.widget.fontFamily
        font.pixelSize: Theme.widget.fontSize
    }

    // ── Every application ─────────────────────────────────────────────────────
    Rectangle {
        id: all
        anchors { bottom: parent.bottom; horizontalCenter: parent.horizontalCenter }
        width:  allLabel.implicitWidth + 28
        height: 30
        radius: height / 2
        color:  allMouse.containsMouse ? Theme.widget.hoverBackground : "transparent"

        Text {
            id: allLabel
            anchors.centerIn: parent
            text:  Translation.tr("All applications") + "  󰄾"
            color: allMouse.containsMouse ? Theme.widget.textColor : Theme.widget.textColorDim
            font.family:    Theme.widget.fontFamily
            font.pixelSize: Theme.widget.fontSizeSmall
        }

        MouseArea {
            id: allMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape:  Qt.PointingHandCursor
            onClicked:    Launcher.showAll("")
        }
    }

    AppMenu {
        id: menu
        anchors.fill: parent
    }
}
