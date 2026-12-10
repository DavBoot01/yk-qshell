pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick

import qs.containers

// Launcher — the two faces of the launcher, in CenterOverlay, a manager (CenterMenu) whose `view` is the face
// shown, each its own contentId:
//   "favorites"  the applications pinned and the most used (FavoritesPanel),
//                what the bar's logo and `toggleFavorites` open first
//   "apps"       every application, with a search field (AppLauncherPanel)
//
// Typing in the favourites goes on in the full list, with what was typed;
// a Backspace in the full list's empty field goes back to the favourites.
CenterMenu {
    id: root

    view:      "favorites"
    contentId: root.view
    content:   root.view === "apps" ? root._apps : root._favorites

    readonly property Component _favorites: Component { FavoritesPanel {} }
    readonly property Component _apps:      Component { AppLauncherPanel {} }

    // What the full list's field starts with, handed over by the favourites.
    property string handOver: ""

    // The favourites, or closed when either face is open.
    function toggleFavorites(screen): void {
        if (root.opened)
            root.close()
        else
            root.showFavorites(screen)
    }

    // The full list, or closed when it is open.
    function toggleAll(screen): void {
        if (root.opened && root.view === "apps")
            root.close()
        else
            root.showAll("", screen)
    }

    function showFavorites(screen): void {
        root.open(screen, "favorites")
    }

    // The full list, its field holding `query`.
    signal queried(string query)
    function showAll(query: string, screen): void {
        // A new panel reads handOver; one kept from before — the panel's content outlives its closing —
        // is told.
        root.handOver = query
        root.open(screen, "apps")
        root.queried(query)
    }
}
