pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick

import qs.containers
import qs.services

// StorageMenu — the storage manager, in CenterOverlay ("center-overlay", contentId "storage"): opened from the
// bar's drive chip, the system page, a toast of a drive plugged in, or `qs ipc call storage open`.
CenterMenu {
    id: root

    contentId: "storage"
    content: Component { StoragePanel {} }

    // "drives" | "space" | "health"
    view: "drives"

    // What a drive is, as a glyph: a stick, a card, an optical drive, a solid-state or a spinning disk.
    function glyph(d: var): string {
        if (!d) return "󰋊"
        if (d.media && d.media.startsWith("optical")) return "󰗮"
        if (d.media && (d.media.startsWith("flash_sd") || d.media.startsWith("flash_mmc")) || d.bus === "sdio") return "󰟜"
        if (d.bus === "usb" || d.removable) return "󰕓"
        if (d.bus === "nvme" || d.rotational === false) return "󰋊"
        return "󱛟"
    }

    // A volume's name for a person: its label, else its kind and size.
    function name(v: var): string {
        if (!v) return ""
        if (v.label) return v.label
        return v.usage === "crypto" ? Translation.tr("Encrypted volume") : v.name
    }
}
