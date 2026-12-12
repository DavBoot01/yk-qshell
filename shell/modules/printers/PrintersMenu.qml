pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick

import qs.containers

// PrintersMenu — the printers and their queue, in CenterOverlay (contentId "printers"): from the bar, the system page, a toast, or `qs ipc call printers open`.
CenterMenu {
    id: root

    contentId: "printers"

    section: "printers"

    sectionTitle: "Printers"

    sectionGlyph: "󰐪"

    sectionGroup: "devices"

    sectionAbout: "The printers of this host, and what they print."
    content: Component { PrintersPanel {} }

    // "printers" | "jobs"
    view: "printers"
}
