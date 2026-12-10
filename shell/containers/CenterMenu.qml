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
Singleton {
    id: root

    // The panel's id in CenterOverlay.
    property string contentId
    property Component content
    // The view the panel shows, for a panel with several; "" for one with none.
    property string view: ""

    readonly property bool opened: PanelManager.isOpen("center-overlay", root.contentId)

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
        PanelManager.open("center-overlay", root.contentId, root.content, screen ?? root.focusedScreen())
    }

    function focusedScreen(): var {
        return PanelManager.focusedScreen()
    }
}
