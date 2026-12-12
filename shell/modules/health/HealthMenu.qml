pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick

import qs.containers
import qs.services

// HealthMenu — the host's services and journal, in CenterOverlay ("center-overlay", contentId "health"):
// opened from the system page, the bar's warning of a failed unit, a toast, or `qs ipc call health open`.
CenterMenu {
    id: root

    contentId: "health"

    section: "health"

    sectionTitle: "Health"

    sectionGlyph: "󰓙"

    sectionGroup: "system"

    sectionAbout: "The services of this host, the failed ones first, and its journal."
    content: Component { HealthPanel {} }

    // "services" | "logs"
    view: "services"

    // The journal of one unit.
    function logsOf(unit: string, screen): void {
        HealthService.unit = unit
        root.open(screen, "logs")
    }

    // A unit's state as a colour's name: "ok", "off", "busy", "bad".
    function tone(active: string): string {
        return active === "active" ? "ok" : active === "failed" ? "bad"
             : active === "activating" || active === "deactivating" || active === "reloading" ? "busy" : "off"
    }
}
