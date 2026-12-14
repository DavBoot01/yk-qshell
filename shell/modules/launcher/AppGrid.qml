pragma ComponentBehavior: Bound

import QtQuick

import qs.themes

// AppGrid — applications as tiles in `columns` columns, one of them selected: a part of the favourites panel
// (FavoritesPanel), which keeps one selection across its parts.
//
//   AppGrid { apps: …; columns: 6; selected: root._sel - offset; onActivated: entry => …; onMenuRequested: … }
GridView {
    id: grid

    property var apps: []
    property int columns: 6
    // The index selected in this grid; -1 or past the end: none here.
    property int selected: -1

    signal activated(var entry)
    // A right click on `entry`, at `at` in the tile's coordinates; `tile` to map it.
    signal menuRequested(var entry, Item tile, point at)

    interactive: false
    model: grid.apps
    cellWidth:  Math.floor(width / Math.max(1, grid.columns))
    cellHeight: Theme.launcher.cellHeight
    highlightFollowsCurrentItem: true
    highlightMoveDuration: Theme.animation.duration
    currentIndex: grid.selected >= 0 && grid.selected < grid.count ? grid.selected : -1

    highlight: Rectangle {
        radius: Theme.rounding.button * 2
        color:  Theme.widget.activeBackground
    }

    delegate: AppTile {
        id: tile
        required property var modelData
        required property int index

        entry:    tile.modelData
        selected: grid.selected === tile.index
        width:    grid.cellWidth
        height:   grid.cellHeight

        onActivated: grid.activated(tile.modelData)
        onMenuRequested: (x, y) => grid.menuRequested(tile.modelData, tile, Qt.point(x, y))
    }
}
