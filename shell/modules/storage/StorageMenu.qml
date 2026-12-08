pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Hyprland

import qs.services

// StorageMenu — the storage manager, in CenterOverlay ("center-overlay", contentId "storage"): opened from the
// bar's drive chip, the system page, a toast of a drive plugged in, or `qs ipc call storage open`.
Singleton {
    id: root

    readonly property Component content: Component { StoragePanel {} }

    readonly property bool opened: PanelManager.activePanelId === "center-overlay" && PanelManager.activeContentId === "storage"

    // "drives" | "space" | "health"
    property string view: "drives"

    function toggle(screen): void {
        if (root.opened)
            PanelManager.close()
        else
            root.open(screen)
    }

    function open(screen, view): void {
        if (view)
            root.view = view
        PanelManager.open("center-overlay", "storage", root.content, screen ?? root.focusedScreen())
    }

    function focusedScreen(): var {
        return Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name)
            ?? (Quickshell.screens.length > 0 ? Quickshell.screens[0] : null)
    }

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
