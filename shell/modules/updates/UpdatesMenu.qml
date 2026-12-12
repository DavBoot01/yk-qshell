pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick

import qs.containers

// UpdatesMenu — what waits to be installed and the news, in CenterOverlay (contentId "updates"): from the bar, the system page, a toast, or `qs ipc call updates open`.
CenterMenu {
    id: root

    contentId: "updates"

    section: "updates"

    sectionTitle: "Updates"

    sectionGlyph: "󰚰"

    sectionGroup: "system"

    sectionAbout: "The packages waiting to be updated on this host."
    content: Component { UpdatesPanel {} }

    // "packages" | "news"
    view: "packages"
}
