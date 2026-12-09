pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell

// The desktop's notifications, from the unit notifications of the shell's application, which is the
// session's notification server: its stream notifications.list, the whole record at every change, joined to
// its question of the same name through StreamJoin; its commands to dismiss, answer, mark seen and quiet.
// The shell keeps nothing of its own: what is listed, seen or quiet is the Plugin's.
//
// ── Properties ────────────────────────────────────────────────────────────────
//   list        — every notification held, newest first, as the Plugin states it:
//                 { id, app, desktop_entry, icon, image, summary, body, default_action, actions: [{key, label}],
//                   reply: {label, placeholder} | null, urgency, category, at, expire_ms, transient,
//                   resident, seen, quiet }
//   groups      — the same, by application: [{ app, key, items, newest, unseen }], the newest first
//   unseen      — how many are not seen yet
//   dnd         — do-not-disturb holds; dndUntil when it ends on its own (ms since the epoch), or 0
//   held        — the Plugin holds the session's notification server; serverLine says why not
//
// ── Signals ───────────────────────────────────────────────────────────────────
//   arrived(n)  — a notification came, or replaced one, since the shell attached: what a popup shows
Singleton {
    id: root

    readonly property string unit: "notifications"

    // ── Lifecycle ─────────────────────────────────────────────────────────────
    readonly property bool ready: _record !== null
    readonly property bool loading: !ready && error === ""
    readonly property string error: join.error

    function initialize(): void {}

    // ── The record ────────────────────────────────────────────────────────────
    property var _record: null

    readonly property var list: _record && _record.notifications ? _record.notifications : []
    readonly property int unseen: _record ? _record.unseen : 0
    readonly property bool dnd: _record ? _record.dnd : false
    readonly property real dndUntil: _record && _record.dnd_until ? _record.dnd_until : 0

    // By application, in the order of each one's newest.
    readonly property var groups: {
        const by = {};
        const out = [];
        for (const n of list) {
            const key = n.desktop_entry || n.app || "";
            if (!(key in by)) {
                by[key] = { "app": n.app, "key": key, "items": [], "newest": n.at, "unseen": 0 };
                out.push(by[key]);
            }
            by[key].items.push(n);
            if (!n.seen)
                by[key].unseen++;
        }
        return out;
    }
    readonly property bool held: _record && _record.server ? _record.server.held : false
    readonly property string serverLine: _record && _record.server ? _record.server.line : ""

    signal arrived(var n)

    // What each notification was when last seen, by id: its time, so that a replacement shows again.
    property var _known: null

    function _take(v: var): void {
        const known = {};
        for (const n of v.notifications || []) {
            known[n.id] = n.at;
            // The first record is what was there before the shell attached: nothing in it pops up.
            if (root._known !== null && root._known[n.id] !== n.at)
                root.arrived(n);
        }
        root._known = known;
        root._record = v;
    }

    // ── Commands ──────────────────────────────────────────────────────────────
    function _command(type: string, payload: var): void {
        if (!Yoke.attached)
            return;
        Yoke.link.command(unit, type, JSON.stringify(payload), null,
                          refusal => console.warn("notifications: " + type + " refused: " + refusal.code));
    }

    function dismiss(id: int): void { _command("notifications.dismiss", { "id": id }) }
    function dismissAll(app: string): void { _command("notifications.dismiss.all", app ? { "app": app } : {}) }
    // `action` is a key the notification offers; "default" is its own click.
    function invoke(id: int, action: string): void { _command("notifications.invoke", { "id": id, "action": action || "default" }) }
    function markSeen(): void {
        if (unseen > 0)
            _command("notifications.seen", {});
    }
    function setDnd(on: bool): void { _command("notifications.dnd.set", { "on": on }) }
    // On for so many minutes, then off on its own.
    function setDndFor(minutes: int): void { _command("notifications.dnd.set", { "on": true, "minutes": minutes }) }
    // On until a time, in ms since the epoch.
    function setDndUntil(at: real): void { _command("notifications.dnd.set", { "on": true, "until": Math.round(at) }) }
    // On until tomorrow at 8.
    function setDndTomorrow(): void {
        const d = new Date();
        d.setDate(d.getDate() + 1);
        d.setHours(8, 0, 0, 0);
        setDndUntil(d.getTime());
    }
    // A notification that takes a reply, answered with text.
    function reply(id: int, text: string): void { _command("notifications.reply", { "id": id, "text": text }) }
    // Every notification of a group (its key: the desktop entry, or the application's name).
    function dismissGroup(key: string): void {
        for (const g of groups)
            if (g.key === key)
                for (const n of g.items)
                    dismiss(n.id);
    }

    StreamJoin {
        id: join

        unit: root.unit
        stream: "notifications.list"
        onValue: v => root._take(v)
    }
}
