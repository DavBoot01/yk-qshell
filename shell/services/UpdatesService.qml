pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell

// What waits to be installed, the distribution's news and a reboot a new kernel wants, from the unit
// updates of the shell's application: its stream updates.status joined to its question, and its command
// updates.check. The upgrade itself is the person's, in a terminal: `upgrade()` opens one running the AUR
// helper, or pacman.
//
// ── Properties ────────────────────────────────────────────────────────────────
//   count       — how many packages wait, the AUR's with them
//   packages    — the repositories': [{name, from, to, repo}]
//   aur         — the AUR's, the same; [] without a helper
//   helper      — "yay", "paru", or ""
//   news        — [{title, link, at}], newest first
//   reboot      — the running kernel was replaced
//   kernel, lastUpgrade (ms), checkedAt (ms), checking, errors
//
// ── Functions ─────────────────────────────────────────────────────────────────
//   check()      — look now
//   upgrade()    — a terminal that upgrades
//   openLink(url)
Singleton {
    id: root

    readonly property string unit: "updates"
    readonly property bool ready: _status !== null
    readonly property string error: join.error
    property string lastError: ""

    function initialize(): void {}

    readonly property int count: _status ? (_status.count ?? 0) : 0
    readonly property var packages: _status ? (_status.packages ?? []) : []
    readonly property var aur: _status ? (_status.aur ?? []) : []
    readonly property string helper: _status && _status.helper ? _status.helper : ""
    readonly property var news: _status ? (_status.news ?? []) : []
    readonly property bool reboot: _status ? !!_status.reboot : false
    readonly property string kernel: _status && _status.kernel ? _status.kernel : ""
    readonly property real lastUpgrade: _status && _status.last_upgrade ? _status.last_upgrade : 0
    readonly property real checkedAt: _status && _status.checked_at ? _status.checked_at : 0
    readonly property bool checking: _status ? !!_status.checking : false
    readonly property var errors: _status ? (_status.errors ?? []) : []

    function check(): void {
        root.lastError = ""
        Yoke.link.command(root.unit, "updates.check", "{}", ack => {
            if (ack.outcome === "OUTCOME_FAILED")
                root.lastError = ack.line
        }, refusal => root.lastError = refusal.message || refusal.code)
    }

    // The terminal named by $TERMINAL, else kitty; it stays open once done, for the output to be read.
    function upgrade(): void {
        const run = (root.helper !== "" ? root.helper : "sudo pacman -Syu")
            + "; echo; read -r -p 'Done: press Enter to close' _"
        Quickshell.execDetached(["sh", "-c", 'exec "${TERMINAL:-kitty}" -e sh -c "$1"', "sh", run])
    }

    function openLink(url: string): void { Quickshell.execDetached(["xdg-open", url]) }

    property var _status: null

    StreamJoin {
        id: join
        unit: root.unit
        stream: "updates.status"
        onValue: v => root._status = v
    }
}
