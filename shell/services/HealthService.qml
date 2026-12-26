pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell

// The host's services and its journal, from the units services and logs of the shell's application (the
// Plugins com.yoke.services, over systemd, and com.yoke.logs, over journalctl). Nothing here speaks to
// systemd or reads the journal.
//
// ── Services ──────────────────────────────────────────────────────────────────
//   failed          — the failed units of both managers, [{name, description, scope, …}], read at start, every
//                     minute and whenever a unit fails; the bar shows them
//   services        — the services of `scope` ("system" | "user"), read while `servicesWanted`, again at
//                     every change the manager signals
//   interactive     — polkit may ask the person before a change of the system's units
//   busy, lastError, lastDone
//   show(name, scope, done(v)), act(verb, name, scope)  — verb: start, stop, restart, reload, enable, disable,
//                     reset-failed
//
// ── The journal ───────────────────────────────────────────────────────────────
//   entries         — the page asked with the filters below, newest first, and, while `live`, what the
//                     journal writes that the filters keep
//   priority (-1 all, else 0–7), unit, grep, boot ("current" | "previous" | "all"), live, more
//   readEntries(), older()
Singleton {
    id: root

    function initialize(): void {}

    // ── Services ──────────────────────────────────────────────────────────────
    property var failed: []
    property bool servicesWanted: false
    property string scope: "system"
    property var services: []
    property bool interactive: false
    property string busy: ""
    property string lastError: ""
    property string lastDone: ""

    function readFailed(): void {
        const seen = []
        let left = 2
        for (const scope of ["system", "user"]) {
            Yoke.link.ask("services", "services.failed", JSON.stringify({ "scope": scope }), answer => {
                const v = Yoke.json(answer)
                for (const u of (v ? v.units ?? [] : []))
                    seen.push(Object.assign({ "scope": scope }, u))
                if (--left === 0)
                    root.failed = seen
            }, refusal => {
                if (--left === 0)
                    root.failed = seen
            })
        }
    }

    function readServices(): void {
        const scope = root.scope
        Yoke.link.ask("services", "services.list", JSON.stringify({ "kind": "service", "scope": scope }), answer => {
            const v = Yoke.json(answer)
            if (v && scope === root.scope)
                root.services = (v.units ?? []).filter(u => u.load_state !== "not-found")
        }, refusal => root.lastError = refusal.message || refusal.code)
    }

    function show(name: string, scope: string, done: var): void {
        Yoke.link.ask("services", "services.show", JSON.stringify({ "unit": name, "scope": scope }),
                      answer => done(Yoke.json(answer)), refusal => done(null))
    }

    function act(verb: string, name: string, scope: string): void {
        root.lastError = ""
        root.lastDone = ""
        root.busy = name
        const type = scope === "user" ? "services.user." + verb : "services." + verb
        Yoke.link.command("services", type, JSON.stringify({ "unit": name }), ack => {
            if (ack.outcome === "OUTCOME_ACCEPTED")
                return
            root.busy = ""
            if (ack.outcome === "OUTCOME_FAILED")
                root.lastError = ack.line
            else
                root.lastDone = ack.line
            root.readServices()
            root.readFailed()
        }, refusal => {
            root.busy = ""
            root.lastError = refusal.message || refusal.code
        })
    }

    // Not shown for a minute, the services and the journal are let go: thousands of fields nobody reads.
    // Opened again, the panel reads them anew.
    Timer {
        interval: 60000
        running: !root.servicesWanted && root.services.length > 0
        onTriggered: root.services = []
    }
    Timer {
        interval: 60000
        running: !root.logsWanted && root.entries.length > 0
        onTriggered: root.entries = []
    }

    onServicesWantedChanged: if (root.servicesWanted) { root.readServices(); root._readPermissions() }
    onScopeChanged: { root.services = []; root.readServices() }

    function _readPermissions(): void {
        Yoke.link.ask("services", "services.permissions", "{}", answer => {
            const v = Yoke.json(answer)
            root.interactive = !!(v && v.interactive)
        }, refusal => {})
    }

    Timer {
        interval: 60000
        repeat: true
        running: Yoke.attached
        triggeredOnStart: true
        onTriggered: root.readFailed()
    }

    // A change on the manager: the list is read again, once the changes settle.
    Timer {
        id: settle
        interval: 600
        onTriggered: {
            root.readServices()
            root.readFailed()
        }
    }

    StreamJoin {
        unit: "services"
        stream: "services.changes"
        question: "services.permissions"
        wanted: root.servicesWanted
        onValue: v => { if (v.unit) settle.restart() }
    }

    Connections {
        target: Yoke.link
        function onReceived(e: var): void {
            if (e.type !== "unit.occurrence.reported")
                return
            if (e.occurrence === "services.unit.failed")
                root.readFailed()
            // A job acknowledged as still running — one waiting on the person's password — has ended.
            if (e.occurrence === "services.job.finished") {
                root.busy = ""
                const d = e.detail ? Yoke.json(e.detail) : null
                if (d && d.failed)
                    root.lastError = d.line ?? e.line
                else
                    root.lastDone = (d && d.line) || e.line || ""
                root.readServices()
                root.readFailed()
            }
        }
    }

    // ── The journal ───────────────────────────────────────────────────────────
    property bool logsWanted: false
    property int priority: -1
    property string unit: ""
    property string grep: ""
    property string boot: "current"
    property bool live: true
    property var entries: []
    property bool more: false
    property bool reading: false
    property string logsError: ""

    readonly property var priorities: ["emerg", "alert", "crit", "err", "warning", "notice", "info", "debug"]

    function _filter(): var {
        const f = { "limit": 200, "boot": root.boot }
        if (root.priority >= 0) f.priority = root.priority
        if (root.unit !== "") f.unit = root.unit
        if (root.grep.trim() !== "") f.grep = root.grep.trim()
        return f
    }

    function readEntries(): void {
        if (!root.logsWanted)
            return
        root.reading = true
        root.logsError = ""
        Yoke.link.ask("logs", "logs.entries", JSON.stringify(root._filter()), answer => {
            root.reading = false
            const v = Yoke.json(answer)
            if (!v)
                return
            const list = (v.entries ?? []).slice().reverse()
            root.entries = list
            root.more = !!v.more || list.length >= 200
            root._seq = list.length > 0 ? Number(list[0].__SEQNUM) : root._seq
        }, refusal => {
            root.reading = false
            root.logsError = refusal.message || refusal.code
        })
    }

    // The page just older than the oldest shown.
    function older(): void {
        if (root.entries.length === 0)
            return
        const f = root._filter()
        f.before = root.entries[root.entries.length - 1].__CURSOR
        root.reading = true
        Yoke.link.ask("logs", "logs.entries", JSON.stringify(f), answer => {
            root.reading = false
            const v = Yoke.json(answer)
            if (!v)
                return
            const list = (v.entries ?? []).slice().reverse()
            root.entries = root.entries.concat(list)
            root.more = !!v.more || list.length >= 200
        }, refusal => {
            root.reading = false
            root.logsError = refusal.message || refusal.code
        })
    }

    onLogsWantedChanged: if (root.logsWanted) root.readEntries()
    onPriorityChanged: root.readEntries()
    onUnitChanged: root.readEntries()
    onBootChanged: root.readEntries()
    onGrepChanged: grepSettle.restart()

    Timer {
        id: grepSettle
        interval: 500
        onTriggered: root.readEntries()
    }

    property real _seq: 0

    // What the journal writes, kept where the filters keep it, newest first, at most 1000.
    function _arrived(list: var): void {
        const g = root.grep.trim().toLowerCase()
        const kept = list.filter(e => Number(e.__SEQNUM) > root._seq
            && (root.priority < 0 || Number(e.PRIORITY ?? 6) <= root.priority)
            && (root.unit === "" || e._SYSTEMD_UNIT === root.unit || e._SYSTEMD_USER_UNIT === root.unit)
            && (g === "" || String(e.MESSAGE ?? "").toLowerCase().includes(g)))
        if (list.length > 0)
            root._seq = Math.max(root._seq, Number(list[list.length - 1].__SEQNUM))
        if (kept.length > 0)
            root.entries = kept.reverse().concat(root.entries).slice(0, 1000)
    }

    StreamJoin {
        unit: "logs"
        stream: "logs.follow"
        question: "logs.status"
        wanted: root.logsWanted && root.live && root.boot !== "previous"
        onValue: v => { if (v.entries) root._arrived(v.entries) }
    }
}
