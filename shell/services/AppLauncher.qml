pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell

// AppLauncher — the session's applications, as their desktop entries state them.
//
// The shell's own, as the tray and the workspaces are: Quickshell reads the
// desktop entries of the XDG data directories and follows them as they change.
// The launcher panel (modules/launcher) shows them in the middle of the screen;
// it is opened through PanelManager ("center-overlay", "apps"), from the bar's
// launcher chip or over IPC (`qs ipc call launcher toggle`).
Singleton {
    id: root

    // Every application an entry asks to be shown, by name.
    readonly property var applications: DesktopEntries.applications.values
        .filter(e => !e.noDisplay)
        .sort((a, b) => a.name.localeCompare(b.name))

    // The applications that match `query`, best first: a name that starts with
    // it, then a name that holds it, then a generic name or a keyword that
    // holds it, then the comment. Every application when the query is empty.
    function search(query: string): var {
        const q = query.trim().toLowerCase()
        if (q === "")
            return root.applications

        const ranked = []
        for (const e of root.applications) {
            const name = e.name.toLowerCase()
            let rank = -1
            if (name.startsWith(q))
                rank = 0
            else if (name.includes(q))
                rank = 1
            else if ((e.genericName ?? "").toLowerCase().includes(q)
                     || (e.keywords ?? []).some(k => k.toLowerCase().includes(q)))
                rank = 2
            else if ((e.comment ?? "").toLowerCase().includes(q))
                rank = 3
            if (rank >= 0)
                ranked.push({ rank: rank, entry: e })
        }
        // Array.sort is stable: within a rank the applications stay by name.
        return ranked.sort((a, b) => a.rank - b.rank).map(r => r.entry)
    }

    // Quickshell reads the desktop entries on the first use of the list: read
    // it at startup, so the launcher's first opening is not an empty grid.
    function initialize(): void {
        void root.applications.length
    }

    // Starts an application as its entry says, detached from the shell.
    function run(entry): void {
        if (entry)
            entry.execute()
    }

    // The icon of an entry, else the theme's generic one for an application;
    // "" when the icon theme has neither, and the panel draws the name's initial.
    function iconOf(entry): string {
        const own = entry?.icon ? Quickshell.iconPath(entry.icon, true) : ""
        return own !== "" ? own : Quickshell.iconPath("application-x-executable", true)
    }
}
