pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Hyprland

import qs.services

// Launcher — the two faces of the launcher, in CenterOverlay ("center-overlay"):
//   "favorites"  the applications pinned and the most used (FavoritesPanel),
//                what the bar's logo and `toggle` open first
//   "apps"       every application, with a search field (AppLauncherPanel)
//
// Typing in the favourites goes on in the full list, with what was typed;
// a Backspace in the full list's empty field goes back to the favourites.
Singleton {
    id: root

    readonly property Component favoritesContent: Component { FavoritesPanel {} }
    readonly property Component appsContent:      Component { AppLauncherPanel {} }

    readonly property bool opened: PanelManager.activePanelId === "center-overlay"

    // What the full list's field starts with, handed over by the favourites.
    property string handOver: ""

    // The favourites, or closed when either face is open.
    function toggle(screen): void {
        if (root.opened)
            PanelManager.close()
        else
            root.showFavorites(screen)
    }

    // The full list, or closed when it is open.
    function toggleAll(screen): void {
        if (root.opened && PanelManager.activeContentId === "apps")
            PanelManager.close()
        else
            root.showAll("", screen)
    }

    function showFavorites(screen): void {
        PanelManager.open("center-overlay", "favorites", root.favoritesContent, screen)
    }

    // The full list, its field holding `query`.
    signal queried(string query)
    function showAll(query: string, screen): void {
        // A new panel reads handOver; one kept from before — the panel's content outlives its closing —
        // is told.
        root.handOver = query
        PanelManager.open("center-overlay", "apps", root.appsContent, screen)
        root.queried(query)
    }

    // The monitor Hyprland has focused, where a key binding was pressed; the
    // first screen without one.
    function focusedScreen(): var {
        return Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name)
            ?? (Quickshell.screens.length > 0 ? Quickshell.screens[0] : null)
    }
}
