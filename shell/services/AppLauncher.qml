pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io

// AppLauncher — the session's applications, as their desktop entries state them.
//
// The shell's own, as the tray and the workspaces are: Quickshell reads the
// desktop entries of the XDG data directories and follows them as they change.
// The launcher (modules/launcher, Launcher) shows them in the middle of the
// screen, from the bar's logo or over IPC (`qs ipc call launcher toggle`):
// first the favourites, the applications pinned, in the order they were
// pinned, then the recent ones; every application once something is typed.
// clearHistory() forgets every launch: the recent ones, not the pinned ones.
// What is pinned and how often each application was started is kept, by
// desktop entry id, in $XDG_STATE_HOME/yk-qshell/launcher.json:
//   { "pinned": ["firefox", …], "launches": { "firefox": { "count": 12, "last": <ms> }, … } }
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

    // ── Pinned and most used ──────────────────────────────────────────────────
    // The applications pinned, in the order they were pinned; an id whose
    // entry is gone (the application was removed) is kept, and shows nothing.
    readonly property var pinned: {
        const byId = root._byId
        return root._pinnedIds.map(id => byId[id]).filter(e => e !== undefined)
    }

    // The applications started, most used first: the launches weigh less as
    // the last one grows old, so what is no longer used gives way.
    readonly property var mostUsed: {
        const byId = root._byId
        const now = Date.now()
        const day = 24 * 60 * 60 * 1000
        const launches = root._launches
        return Object.keys(launches)
            .filter(id => byId[id] !== undefined && launches[id].count > 0)
            .map(id => {
                const age = (now - (launches[id].last ?? 0)) / day
                const weight = age < 7 ? 1 : age < 30 ? 0.6 : 0.3
                return { entry: byId[id], score: launches[id].count * weight, last: launches[id].last ?? 0 }
            })
            .sort((a, b) => b.score - a.score || b.last - a.last)
            .map(r => r.entry)
    }

    // The applications started and not pinned, the last started first.
    readonly property var recent: {
        const byId = root._byId
        const launches = root._launches
        const pinned = new Set(root._pinnedIds)
        return Object.keys(launches)
            .filter(id => byId[id] !== undefined && !pinned.has(id) && launches[id].count > 0)
            .sort((a, b) => (launches[b].last ?? 0) - (launches[a].last ?? 0))
            .map(id => byId[id])
    }
    // Forgets every launch: nothing is recent, nothing most used; the pinned ones stay.
    function clearHistory(): void {
        stored.launches = {}
    }

    // At most `limit` applications for the favourites panel: the pinned ones,
    // then the most used that are not pinned.
    function favorites(limit: int): var {
        const pinned = root.pinned
        const ids = new Set(pinned.map(e => e.id))
        return pinned.concat(root.mostUsed.filter(e => !ids.has(e.id))).slice(0, limit)
    }

    function isPinned(entry): bool {
        return entry ? root._pinnedIds.includes(entry.id) : false
    }

    function pin(entry): void {
        if (entry && !root.isPinned(entry))
            stored.pinned = root._pinnedIds.concat([entry.id])
    }

    function unpin(entry): void {
        if (entry)
            stored.pinned = root._pinnedIds.filter(id => id !== entry.id)
    }

    function togglePin(entry): void {
        if (root.isPinned(entry))
            root.unpin(entry)
        else
            root.pin(entry)
    }

    // Quickshell reads the desktop entries on the first use of the list: read
    // it at startup, so the launcher's first opening is not an empty grid.
    function initialize(): void {
        void root.applications.length
        mkdir.running = true
    }

    // Starts an application as its entry says, detached from the shell, and
    // counts the launch.
    function run(entry): void {
        if (!entry)
            return
        entry.execute()
        const launches = Object.assign({}, root._launches)
        const was = launches[entry.id] ?? { count: 0, last: 0 }
        launches[entry.id] = { count: was.count + 1, last: Date.now() }
        stored.launches = launches
    }

    // The icon of an entry, else the theme's generic one for an application;
    // "" when the icon theme has neither, and the panel draws the name's initial.
    function iconOf(entry): string {
        const own = entry?.icon ? Quickshell.iconPath(entry.icon, true) : ""
        return own !== "" ? own : Quickshell.iconPath("application-x-executable", true)
    }

    // ── Store ─────────────────────────────────────────────────────────────────
    readonly property string _stateDir:
        (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/yk-qshell"

    readonly property var _byId: {
        const m = {}
        for (const e of DesktopEntries.applications.values)
            m[e.id] = e
        return m
    }
    readonly property var _pinnedIds: stored.pinned ? Array.from(stored.pinned) : []
    readonly property var _launches: stored.launches && typeof stored.launches === "object" ? stored.launches : ({})

    // The directory is made before the file is first written.
    Process {
        id: mkdir
        command: ["mkdir", "-p", root._stateDir]
    }

    FileView {
        id: store
        path: root._stateDir + "/launcher.json"
        // Another instance of the shell, run from a worktree, may write it too.
        watchChanges: true
        onFileChanged: reload()
        onAdapterUpdated: writeAdapter()
        // No file yet: nothing pinned, nothing started.
        printErrors: false

        JsonAdapter {
            id: stored
            property var pinned:   []
            property var launches: ({})
        }
    }
}
