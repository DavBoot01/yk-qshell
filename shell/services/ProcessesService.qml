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
//                  threads, nice, priority, started_at, kernel_thread, command_line?}], as `sort` and `search` ask
//   matched    — how many processes the search matched, of `total`
//   sort       — "cpu" | "memory" | "name" | "pid";  mine — only this account's;  search — a part of the name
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
    property bool mine: false
    property string search: ""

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
    onMineChanged: root.refresh()
    onSearchChanged: root.refresh()
    onWantedChanged: if (root.wanted) { root.refresh(); root._who() }

    function refresh(): void {
        if (!root.wanted)
            return
        const q = { "sort": root.sort, "limit": 200 }
        if (root.mine && root.me !== "")
            q.user = root.me
        const s = root.search.trim()
        if (s !== "")
            q.name = "*" + s.replace(/\*/g, "") + "*"
        Yoke.link.ask(unit, "processes.list", JSON.stringify(q), answer => {
            const v = Yoke.json(answer)
            if (!v)
                return
            root.list = v.processes ?? []
            root.matched = v.matched ?? root.list.length
            root.total = v.total ?? root.matched
        }, refusal => root.lastError = refusal.message || refusal.code)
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

    StreamJoin {
        id: join

        unit: root.unit
        stream: "processes.top"
        wanted: root.wanted
        onValue: v => root._top = v
    }
}
