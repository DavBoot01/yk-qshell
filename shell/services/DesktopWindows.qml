pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell

// The windows of hyprland-vdm's desktops, from the unit desktops (the Plugin io.github.davboot01.hyprland-vdm
// 0.8.0): its stream desktops.windows, joined to its question of the same name through StreamJoin, and its
// commands to focus a window and move one to a desktop, a slot and a position. What the overview draws its
// miniatures from; the pictures of the windows are the shell's own (ScreencopyView, matched by address).
//
// The stream flows only while `wanted` is true: the overview sets it while it is open.
//
// ── Properties ────────────────────────────────────────────────────────────────
//   wanted     — follow the stream; false stops it
//   hold       — keep the record as it is: what comes meanwhile is applied when hold goes back to false
//                (the overview holds it while a window is dragged, so its miniatures stay)
//   available  — hyprland-vdm answered; reason says why not, "" when it did
//   desktops   — one entry per desktop, in index order:
//                { index, name, active (a group shows it), slots: [
//                    { slot, connector, output, group, static, workspace, active,
//                      geometry: { x, y, w, h, scale } (the output's place and size, logical pixels),
//                      reserved: { top, right, bottom, left },
//                      windows: [{ address, class, title, x, y, w, h (relative to the output),
//                                  floating, fullscreen, pinned, focus,
//                                  home (the monitor it goes back to when it returns, or null),
//                                  sticky (on every desktop of its monitor, hyprland-vdm 0.11) }] } ],
//                  scratchpads (hyprland-vdm 0.10, those holding windows): [
//                    { name, open (the connector it is open on, or null), windows: [as above, relative to the
//                      monitor they are on] } ] }
//
// ── Methods ───────────────────────────────────────────────────────────────────
//   focus(address)                      — focus a window; its group switches to its desktop
//   move(address, desktop, slot, x, y)  — move a window to a desktop, onto a slot; a floating window at
//                                         x, y relative to the output (both < 0: where hyprland-vdm puts it)
//   Putting a window into a scratchpad, and making it sticky, are VirtualDesktops'.
//   Each does nothing while the shell is not attached or hyprland-vdm is not available.
Singleton {
    id: root

    readonly property string unit: "desktops"

    property bool wanted: false
    property bool hold: false

    readonly property bool ready: _record !== null
    readonly property string error: join.error
    readonly property bool available: _record ? _record.available === true : false
    readonly property string reason: _record && !_record.available && _record.reason ? _record.reason : ""

    property var _record: null
    property var _pending: null

    onHoldChanged: {
        if (!hold && _pending !== null) {
            _record = _pending;
            _pending = null;
        }
    }

    readonly property var desktops: available
        ? (_record.desktops || []).slice().sort((a, b) => a.index - b.index)
        : []

    function initialize(): void {}

    function _command(type: string, payload: var): void {
        if (!Yoke.attached || !available)
            return;
        Yoke.link.command(unit, type, JSON.stringify(payload), null,
                          refusal => console.warn("desktops: " + type + " refused: " + refusal.code));
    }

    function focus(address: string): void {
        _command("desktops.window.focus", { "window": address });
    }

    function move(address: string, desktop: int, slot: int, x: real, y: real): void {
        const p = { "window": address, "desktop": desktop, "slot": slot };
        if (x >= 0 && y >= 0) {
            p.x = Math.round(x);
            p.y = Math.round(y);
        }
        _command("desktops.window.move", p);
    }

    StreamJoin {
        id: join

        unit: root.unit
        stream: "desktops.windows"
        wanted: root.wanted
        onValue: v => {
            if (root.hold)
                root._pending = v;
            else
                root._record = v;
        }
    }
}
