pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell

// The account's session and the host's power actions, from the unit session of the shell's application: its
// stream session.status joined to its question, and its commands. Nothing here speaks to logind.
//
// ── Properties ────────────────────────────────────────────────────────────────
//   available     — logind names a graphical session of the account
//   locked        — the session is locked
//   keepAwake     — the Plugin holds the host awake (an idle inhibitor)
//   can           — by action, logind's answer: "yes" | "challenge" | "no" | "na"
//   inhibitors    — what holds the host back: [{what, who, why, mode, uid, pid}]
//   locker        — the program the Plugin locks with, "" when it runs none; "client" when the shell does
//   clientLocker  — the shell draws the lock (the Plugin runs with --client-locker)
//   lockWanted    — logind asked for a lock, and nobody unlocked since (with a client locker)
//   lastError     — the last command's failure
//
// ── Functions ─────────────────────────────────────────────────────────────────
//   lock(), logout(), suspend(), hibernate(), reboot(firmware), poweroff(), setKeepAwake(on)
//   setLockerLocked(on) — the shell's lock is up (true), or a person unlocked it (false)
//   may(action)   — logind lets the account do it ("yes" or "challenge")
Singleton {
    id: root

    readonly property string unit: "session"

    readonly property bool ready: _status !== null
    readonly property string error: join.error
    property string lastError: ""
    // The command in flight, by its name: "" while none is.
    property string busy: ""

    function initialize(): void {}

    readonly property var session: _status ? _status.session : null
    readonly property bool available: session !== null && session !== undefined
    readonly property bool locked: _status ? !!_status.locked : false
    readonly property bool keepAwake: _status ? !!_status.keep_awake : false
    readonly property var can: _status ? (_status.can ?? {}) : ({})
    readonly property var inhibitors: _status ? (_status.inhibitors ?? []) : []
    readonly property string locker: _status && _status.locker ? _status.locker : ""
    readonly property bool clientLocker: locker === "client"
    readonly property bool lockWanted: _status ? !!_status.lock_wanted : false

    function may(action: string): bool {
        const answer = root.can[action];
        return answer === "yes" || answer === "challenge";
    }

    function lock(): void { root._command("session.lock", {}) }
    function logout(): void { root._command("session.logout", {}) }
    function suspend(): void { root._command("session.suspend", {}) }
    function hibernate(): void { root._command("session.hibernate", {}) }
    function reboot(firmware: bool): void { root._command("session.reboot", firmware ? { "firmware": true } : {}) }
    function poweroff(): void { root._command("session.poweroff", {}) }
    function setKeepAwake(on: bool): void {
        root._command("session.keep-awake.set", on ? { "on": true, "why": "kept awake from the shell" } : { "on": false })
    }

    function setLockerLocked(on: bool): void {
        Yoke.link.command(unit, "session.locker.set", JSON.stringify({ "locked": on }), ack => {
            if (ack.outcome === "OUTCOME_FAILED")
                root.lastError = ack.line;
        }, refusal => root.lastError = refusal.message || refusal.code);
    }

    property var _status: null

    function _command(type: string, payload: var): void {
        root.lastError = "";
        root.busy = type;
        Yoke.link.command(unit, type, JSON.stringify(payload), ack => {
            root.busy = "";
            if (ack.outcome === "OUTCOME_FAILED")
                root.lastError = ack.line;
        }, refusal => {
            root.busy = "";
            root.lastError = refusal.message || refusal.code;
        });
    }

    StreamJoin {
        id: join

        unit: root.unit
        stream: "session.status"
        onValue: v => root._status = v
    }
}
