pragma ComponentBehavior: Bound

import QtQuick

import qs.themes
import qs.services

// FavoritesPanel — the launcher's first face (Launcher, contentId "favorites"),
// shown by CenterOverlay.
//
// Two parts, a line between them: the favourites, the applications pinned in
// the order they were pinned (at most Theme.launcher.favoritesColumns ×
// favoritesRows), and the recent ones, those started and not pinned, the last
// started first (at most favoritesColumns × recentRows), with a button that
// clears their history. The panel is as large as what it shows.
//   typing         goes on in every application (AppLauncherPanel), with what was typed
//   Tab            every application
//   ← → ↑ ↓        move the selection, from one part to the other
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
    readonly property var pinned: AppLauncher.pinned.slice(0, root._columns * Math.max(1, Theme.launcher.favoritesRows))
    readonly property var recent: AppLauncher.recent.slice(0, root._columns * Math.max(1, Theme.launcher.recentRows))
    readonly property int _pinnedRows: Math.max(1, Math.ceil(root.pinned.length / root._columns))
    readonly property int _recentRows: Math.ceil(root.recent.length / root._columns)
    readonly property bool _hasRecent: root.recent.length > 0

    // The selection, across both parts: the pinned ones first, then the recent ones.
    property int _sel: 0
    readonly property var _all: root.pinned.concat(root.recent)
    on_AllChanged: root._sel = Math.max(0, Math.min(root._sel, root._all.length - 1))

    // CenterOverlay's size for this content.
    readonly property real preferredWidth:  root._columns * Theme.launcher.favoritesCellWidth
    readonly property real preferredHeight: pinnedTitle.height + 12 + root._pinnedRows * Theme.launcher.cellHeight
        + (root._hasRecent ? divider.anchors.topMargin + divider.height + 12 + recentHead.height + 12
                             + root._recentRows * Theme.launcher.cellHeight : 0)
        + 8 + all.height

    function _start(entry): void {
        AppLauncher.run(entry)
        root.done()
    }

    // Up or down a row, in the same column; past the last row of a part, into the other.
    function _vertical(by: int): void {
        const p = root.pinned.length
        const inPinned = root._sel < p
        const i = inPinned ? root._sel : root._sel - p
        const n = inPinned ? p : root.recent.length
        const col = i % root._columns
        const target = i + by * root._columns
        if (target >= 0 && target < n) {
            root._sel = (inPinned ? 0 : p) + target
        } else if (target >= n && inPinned && root.recent.length > 0) {
            root._sel = p + Math.min(col, root.recent.length - 1)
        } else if (target < 0 && !inPinned && p > 0) {
            const lastRow = Math.floor((p - 1) / root._columns) * root._columns
            root._sel = Math.min(lastRow + col, p - 1)
        }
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
            root._sel = Math.max(0, root._sel - 1); break
        case Qt.Key_Right:
            root._sel = Math.min(root._all.length - 1, root._sel + 1); break
        case Qt.Key_Up:
            root._vertical(-1); break
        case Qt.Key_Down:
            root._vertical(1); break
        case Qt.Key_Return:
        case Qt.Key_Enter:
            if (root._sel >= 0 && root._sel < root._all.length)
                root._start(root._all[root._sel])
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

    // ── Favourites ────────────────────────────────────────────────────────────
    Text {
        id: pinnedTitle
        anchors { top: parent.top; left: parent.left; leftMargin: 8 }
        text: Translation.tr("Favorites")
        color: Theme.widget.textColorDim
        font.family:    Theme.widget.fontFamily
        font.pixelSize: Theme.widget.fontSize
        font.bold:      true
    }

    AppGrid {
        id: pinnedGrid
        anchors { top: pinnedTitle.bottom; topMargin: 12; left: parent.left; right: parent.right }
        height: root._pinnedRows * Theme.launcher.cellHeight
        apps: root.pinned
        columns: root._columns
        selected: root._sel
        onActivated: entry => root._start(entry)
        onMenuRequested: (entry, tile, at) => menu.openAt(entry, tile.mapToItem(menu, at.x, at.y))
    }

    Text {
        anchors.centerIn: pinnedGrid
        width: pinnedGrid.width - 32
        visible: root.pinned.length === 0
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.Wrap
        text:    Translation.tr("Nothing pinned yet: pin an application with a right click, or type to search them all")
        color:   Theme.widget.textColorDim
        font.family:    Theme.widget.fontFamily
        font.pixelSize: Theme.widget.fontSize
    }

    // ── Recent ────────────────────────────────────────────────────────────────
    Rectangle {
        id: divider
        visible: root._hasRecent
        anchors { top: pinnedGrid.bottom; topMargin: 10; left: parent.left; right: parent.right; leftMargin: 8; rightMargin: 8 }
        height: 1
        color: Theme.colors.outline
    }

    Item {
        id: recentHead
        visible: root._hasRecent
        anchors { top: divider.bottom; topMargin: 12; left: parent.left; right: parent.right; leftMargin: 8; rightMargin: 8 }
        height: Math.max(recentTitle.implicitHeight, clear.height)

        Text {
            id: recentTitle
            anchors { left: parent.left; verticalCenter: parent.verticalCenter }
            text: Translation.tr("Recent")
            color: Theme.widget.textColorDim
            font.family:    Theme.widget.fontFamily
            font.pixelSize: Theme.widget.fontSize
            font.bold:      true
        }

        // Forgets the history of launches; the pinned applications stay.
        Rectangle {
            id: clear
            anchors { right: parent.right; verticalCenter: parent.verticalCenter }
            width:  clearLabel.implicitWidth + 24
            height: 26
            radius: height / 2
            color:  clearMouse.containsMouse ? Theme.widget.hoverBackground : "transparent"

            Text {
                id: clearLabel
                anchors.centerIn: parent
                text:  "󰃢  " + Translation.tr("Clear")
                color: clearMouse.containsMouse ? Theme.widget.textColor : Theme.widget.textColorDim
                font.family:    Theme.widget.fontFamily
                font.pixelSize: Theme.widget.fontSizeSmall
            }

            MouseArea {
                id: clearMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape:  Qt.PointingHandCursor
                onClicked:    AppLauncher.clearHistory()
            }
        }
    }

    AppGrid {
        id: recentGrid
        visible: root._hasRecent
        anchors { top: recentHead.bottom; topMargin: 12; left: parent.left; right: parent.right }
        height: root._recentRows * Theme.launcher.cellHeight
        apps: root.recent
        columns: root._columns
        selected: root._sel - root.pinned.length
        onActivated: entry => root._start(entry)
        onMenuRequested: (entry, tile, at) => menu.openAt(entry, tile.mapToItem(menu, at.x, at.y))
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
