pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick

import qs.containers

// ContainersMenu — the containers and images, in CenterOverlay ("center-overlay", contentId "containers"):
// opened from the bar's chip while one runs, the system page, a toast, or `qs ipc call containers open`.
CenterMenu {
    id: root

    contentId: "containers"

    section: "containers"

    sectionTitle: "Containers"

    sectionGlyph: "󰡨"

    sectionGroup: "system"

    sectionAbout: "The containers and images of this host, Docker's and Podman's."
    content: Component { ContainersPanel {} }

    // "containers" | "images"
    view: "containers"
}
