pragma ComponentBehavior: Bound

import QtQuick
import Quickshell

import qs.services

// CenterMenu — the base of a manager shown in CenterOverlay: a singleton of a module that opens, toggles and
// tells whether its panel is shown, from the bar, a page, a toast or IPC.
//
//   pragma Singleton
//   CenterMenu {
//       contentId: "printers"
//       content: Component { PrintersPanel {} }
//       view: "printers"            // "printers" | "jobs"
//   }
//
// `open(screen, view, detail)` shows the panel on `screen`, else on the focused one. A `view` given becomes
// `view`; before the panel is asked for, `opening(view, detail)` is emitted, for a menu keeping its view, or
// more, elsewhere.
//
// A manager that sets things up names its `section`: it is then shown in the settings, beside the others
// (PanelManager.sections), under `sectionTitle`, `sectionGlyph` and `sectionGroup` — and `opened` tells
// whether its section is the one shown.
Singleton {
    id: root

    // The panel's id in CenterOverlay.
    property string contentId
    property Component content
    // The view the panel shows, for a panel with several; "" for one with none.
    property string view: ""

    // Its section in the settings, "" for a manager on its own.
    property string section: ""
    property string sectionTitle: ""
    property string sectionGlyph: ""
    // "connections" | "devices" | "system" | "appearance"
    property string sectionGroup: ""
    // A line under the section's title: what it holds.
    property string sectionAbout: ""
    readonly property bool opened: root.section !== ""
        ? PanelManager.isOpen("center-overlay", "settings") && PanelManager.section === root.section
        : PanelManager.isOpen("center-overlay", root.contentId)

    signal opening(string view, var detail)

    function toggle(screen): void {
        if (root.opened)
            root.close()
        else
            root.open(screen)
    }

    // Closes the panel, where it is the one shown.
    function close(): void {
        if (root.opened)
            PanelManager.close()
    }

    function open(screen, view, detail): void {
        if (view)
            root.view = view
        root.opening(view ?? "", detail)
        const on = screen ?? (PanelManager.isOpen("center-overlay", "settings") ? PanelManager.activeScreen : root.focusedScreen())
        if (root.section !== "" && PanelManager.settingsContent !== null) {
            PanelManager.section = root.section
            PanelManager.open("center-overlay", "settings", PanelManager.settingsContent, on)
        } else {
            PanelManager.open("center-overlay", root.contentId, root.content, on)
        }
    }

    function focusedScreen(): var {
        return PanelManager.focusedScreen()
    }
}
