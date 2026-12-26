pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell

// The host's processes, from the unit processes of the shell's application (the Plugin com.yoke.processes,
// reading /proc): the summary and the busiest, joined to its stream while the manager shows them; a page of
// the list, sorted and searched, read again every few seconds; one process whole; and the commands that
// signal and renice. Nothing here reads /proc.
//
// ── Properties ────────────────────────────────────────────────────────────────
//   wanted     — the manager is open: the summary flows and the list is read again every `every` ms
//   summary    — {cpu_percent, load, memory{total_bytes, available_bytes}, swap{…}, tasks{…}, threads, ncpu, uptime_s}
//   list       — [{pid, ppid, start, name, user, uid, state, cpu_percent, cpu_time_s, rss_bytes, virt_bytes,
//                  threads, nice, priority, started_at, kernel_thread, command_line?, depth, context}], as
//                  `sort`, `user`, `search` and `tree` ask; `depth` is 0 and `context` false but in the tree
//   matched    — how many processes the search matched, of `total`
//   sort       — "cpu" | "memory" | "name" | "pid";  search — a part of the name
//   user       — only this account's processes, "" for every account's;  mine — `user` is this account
//   users      — every account seen owning a process since the manager opened, by name
//   tree       — every process under its parent, the children in `sort`'s order; a process the search or
//                the user leaves out is shown, as `context`, where one it keeps runs under it
//   me         — this account's name, from processes.permissions
//   lastError, lastDone
//
// ── Functions ─────────────────────────────────────────────────────────────────
//   details(pid, start, done(v | null)), signal(p, name), renice(p, nice), refresh()
Singleton {
    id: root

    readonly property string unit: "processes"

    property bool wanted: false
    property int every: 2000

    property string sort: "cpu"
    property string user: ""
    readonly property bool mine: user !== "" && user === me
    property bool tree: false
    property string search: ""
    property var users: []

    readonly property var summary: _top ? _top.summary : null
    property var list: []
    property int matched: 0
    property int total: 0
    property string me: ""
    readonly property string error: join.error
    property string lastError: ""
    property string lastDone: ""
    // The process a kill was asked once for, "pid:start": the second click kills it.
    property string armed: ""

    function initialize(): void {}

    onSortChanged: root.refresh()
    onUserChanged: root.refresh()
    onTreeChanged: root.refresh()
    onSearchChanged: root.refresh()
    onWantedChanged: if (root.wanted) { root.refresh(); root._who() }

    function refresh(): void {
        if (!root.wanted)
            return
        if (root.tree) {
            root._readAll(0, [])
            return
        }
        const q = { "sort": root.sort, "limit": 200 }
        if (root.user !== "")
            q.user = root.user
        const s = root.search.trim()
        if (s !== "")
            q.name = "*" + s.replace(/\*/g, "") + "*"
        Yoke.link.ask(unit, "processes.list", JSON.stringify(q), answer => {
            const v = Yoke.json(answer)
            if (!v || root.tree)
                return
            const list = v.processes ?? []
            root._saw(list)
            root.list = list.map(p => Object.assign(p, { "depth": 0, "context": false }))
            root.matched = v.matched ?? root.list.length
            root.total = v.total ?? root.matched
        }, refusal => root.lastError = refusal.message || refusal.code)
    }

    // Every process, by pages of the most the Plugin gives, then laid out as the tree.
    function _readAll(offset: int, got: var): void {
        Yoke.link.ask(unit, "processes.list", JSON.stringify({ "sort": "pid", "offset": offset, "limit": 500 }), answer => {
            const v = Yoke.json(answer)
            if (!v || !root.tree)
                return
            const page = v.processes ?? []
            const all = got.concat(page)
            if (page.length > 0 && all.length < (v.matched ?? 0) && offset < 20000) {
                root._readAll(offset + page.length, all)
                return
            }
            root._saw(all)
            root._layOut(all)
        }, refusal => root.lastError = refusal.message || refusal.code)
    }

    // The tree, depth first, each one's children in the order asked. With a search or a user, what they keep
    // is shown with every process above it, those as context; the rest is left out.
    function _layOut(all: var): void {
        const s = root.search.trim().toLowerCase()
        const keeps = p => (root.user === "" || p.user === root.user) && (s === "" || p.name.toLowerCase().includes(s))
        const byPid = {}
        for (const p of all)
            byPid[p.pid] = p
        const children = {}
        const roots = []
        for (const p of all) {
            if (p.ppid !== p.pid && byPid[p.ppid] !== undefined)
                (children[p.ppid] = children[p.ppid] || []).push(p)
            else
                roots.push(p)
        }
        // Shown: kept, or above one kept.
        const shown = {}
        let matched = 0
        for (const p of all) {
            if (!keeps(p))
                continue
            matched++
            for (let q = p, guard = 0; q && !shown[q.pid] && guard < 1000; q = byPid[q.ppid], guard++)
                shown[q.pid] = true
        }
        const order = ({
            "cpu": (a, b) => b.cpu_percent - a.cpu_percent || b.rss_bytes - a.rss_bytes,
            "memory": (a, b) => b.rss_bytes - a.rss_bytes,
            "name": (a, b) => a.name.localeCompare(b.name) || a.pid - b.pid,
            "pid": (a, b) => a.pid - b.pid
        })[root.sort] ?? ((a, b) => a.pid - b.pid)
        const out = []
        const walk = (p, depth) => {
            if (!shown[p.pid])
                return
            out.push(Object.assign(p, { "depth": depth, "context": !keeps(p) }))
            for (const c of (children[p.pid] ?? []).sort(order))
                if (c.pid !== p.pid)
                    walk(c, depth + 1)
        }
        for (const r of roots.sort(order))
            walk(r, 0)
        root.list = out
        root.matched = matched
        root.total = all.length
    }

    function _saw(list: var): void {
        const seen = new Set(root.users)
        const before = seen.size
        for (const p of list)
            if (p.user)
                seen.add(p.user)
        if (seen.size !== before)
            root.users = Array.from(seen).sort()
    }

    // One process whole: its command line, owner, cgroup, open files, its I/O, and whether it may be acted on
    // (`guard`: {acts, code, reason}).
    function details(pid: int, start: real, done: var): void {
        Yoke.link.ask(unit, "processes.details", JSON.stringify({ "pid": pid, "start": start }),
                      answer => done(Yoke.json(answer)), refusal => done(null))
    }

    function signal(p: var, name: string): void {
        root._command("processes.signal", { "pid": p.pid, "start": p.start, "signal": name })
    }

    function renice(p: var, nice: int): void {
        root._command("processes.renice", { "pid": p.pid, "start": p.start, "nice": Math.max(-20, Math.min(19, nice)) })
    }

    property var _top: null

    function _who(): void {
        if (root.me !== "")
            return
        Yoke.link.ask(unit, "processes.permissions", "{}", answer => {
            const v = Yoke.json(answer)
            root.me = v && v.account ? v.account.user : ""
        }, refusal => {})
    }

    function _command(type: string, payload: var): void {
        root.lastError = ""
        root.lastDone = ""
        Yoke.link.command(unit, type, JSON.stringify(payload), ack => {
            if (ack.outcome === "OUTCOME_FAILED")
                root.lastError = ack.line
            else
                root.lastDone = ack.line
            root.refresh()
        }, refusal => root.lastError = refusal.message || refusal.code)
    }

    Timer {
        interval: root.every
        repeat: true
        running: root.wanted
        onTriggered: root.refresh()
    }

    // The manager closed for a minute, the list is let go; opened again, it is read anew.
    Timer {
        interval: 60000
        running: !root.wanted && (root.list.length > 0 || root._top !== null)
        onTriggered: {
            root.list = []
            root._top = null
        }
    }

    StreamJoin {
        id: join

        unit: root.unit
        stream: "processes.top"
        wanted: root.wanted
        onValue: v => root._top = v
    }
}
