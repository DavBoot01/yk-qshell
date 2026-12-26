pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io

// The virtual desktops of hyprland-vdm, from the unit desktops of the shell's application (the Plugin
// io.github.davboot01.hyprland-vdm): its stream desktops.status, the whole record at every change, joined to
// its question of the same name through StreamJoin; its commands to switch, rename, move a window, force a
// monitor profile, create and destroy desktops, and arrange the monitors by hand; its question desktops.capture,
// the profile for the monitors as they are. Every monitor shows the same desktop. Every monitor shows the same desktop: the shell keeps
// nothing of its own, what is there and which is active is hyprland-vdm's.
//
// ── Properties ────────────────────────────────────────────────────────────────
//   available   — Hyprland and hyprland-vdm are there; reason says why not, "" when they are
//   count       — how many desktops there are; 0 when not available
//   active      — the active desktop of the group main; 0 when unknown
//   desktops    — one entry per desktop, in index order:
//                 { index, name, windows, occupied (windows > 0), active (index === active),
//                   properties (hyprland-vdm 0.9: { layout, layout_opts, gaps_in, gaps_out, border_size,
//                   no_rounding, no_shadow, decorate, wallpaper }, the fields set), runtime (the fields of them
//                   set at runtime), scratchpads (hyprland-vdm 0.10: [{ name, windows }], those holding windows) }
//   current     — the entry of the active desktop, or null
//   profile     — the monitor profile applied, { name, kind, forced }, or null
//   profiles    — the profiles that exist, [{ name, applicable }]
//   min / max   — the bounds of count; equal when the number of desktops is fixed
//   dynamic     — hyprland-vdm keeps spare empty desktops itself: { spare, shrink_delay_ms }, or null
//   canCreate   — createDesktop() would add a desktop: the number is variable, below max, not dynamic
//   canDestroy  — destroyDesktop() would remove one: the number is variable, above min, not dynamic
//   session     — hyprland-vdm's session (0.7): { file, pending }, pending the windows reopened after a restart
//                 that still wait to go back to their place; null before 0.7 or with sessions off
//   pending     — session.pending, 0 without a session
//   lid         — the laptop's lid (hyprland-vdm 0.6): { output, closed, source }, closed whether hyprland-vdm
//                 counts it closed, source "device" (the lid switch), "acpi" (read at load) or "manual"
//                 (setLid()); null without an output declared with lid = true
//   editing     — the monitors are being arranged by hand (hyprland-vdm 0.8, editLayout()): hyprland-vdm applies
//                 no profile until the configuration is reloaded or cancelLayout(); false before 0.8
//   slots       — the monitors hyprland-vdm manages, in slot order:
//                 { slot, connector, output (its declaration), group, static, desktop, wallpaper, scratchpad };
//                 desktop is the active desktop of the slot's group, 0 for a static slot (its own workspace,
//                 no desktop); wallpaper the image of the desktop it shows, or null (hyprland-vdm 0.9);
//                 scratchpad the scratchpad open on it, { desktop, name }, or null (hyprland-vdm 0.10)
//   scratchpads — the scratchpads declared with vdm.scratchpad (hyprland-vdm 0.10): [{ name, exec }], every
//                 desktop has each of them
//   sticky      — the sticky windows (hyprland-vdm 0.11): [{ address, connector }], on every desktop of the
//                 output they follow
//
// ── Signals ───────────────────────────────────────────────────────────────────
//   switched(desktop) — the active desktop of the group main changed; not for the first record, nor when
//                       hyprland-vdm comes or goes
//
// ── Methods ───────────────────────────────────────────────────────────────────
//   switchTo(desktop)              — show desktop on every monitor
//   next() / prev()                — show the next or the previous desktop
//   rename(desktop, name)          — name a desktop, until Hyprland's config is reloaded
//   moveWindowTo(desktop, follow)  — move the focused window there; follow switches with it
//   setProfile(name)               — force a monitor profile; "auto" goes back to automatic selection
//   createDesktop(name)            — add a desktop at the end; name may be ""
//   destroyDesktop(desktop)        — remove a desktop: its windows go to the previous one, and the
//                                    following ones are renumbered
//   forgetPlaces()                 — drop the places still waiting for their window (session.pending to 0)
//   setLid(state)                  — "closed" or "open" overrides the lid, "auto" follows the lid switch again
//   editLayout() / cancelLayout()  — start arranging the monitors by hand, or stop and go back to the profile
//   setProperties(desktop, props)  — set properties of a desktop over the configuration (hyprland-vdm 0.9), as
//                                    vdm.desktop takes them, e.g. { layout: "master" }; they outlast a reload,
//                                    and a restart where hyprland-vdm keeps a session
//   layoutOf(desktop)              — the layout a desktop arranges its windows with: its own, else Hyprland's
//   cycleLayout(desktop, step)     — the next (step 1) or previous (-1) of `layouts` on a desktop
//   resetProperties(desktop, fields) — drop the fields set at runtime; all of them with []
//   toggleScratchpad(name)         — summon the current desktop's scratchpad on the focused monitor, or
//                                    dismiss it (hyprland-vdm 0.10)
//   moveToScratchpad(name, address) — put a window into the current desktop's scratchpad, or take it back
//                                    out; address "" is the focused window
//   setSticky(address, on)         — put a window on every desktop of its monitor, or not (hyprland-vdm 0.11);
//                                    address "" is the focused window
//   Each does nothing while the shell is not attached or hyprland-vdm is not available.
//   capture(name, done)            — asks the profile `name` for the monitors as they are; done(result) gets
//                                    { text, lines, warnings }, or { error } when it cannot be had
//
// ── Lifecycle ─────────────────────────────────────────────────────────────────
//   ready once a record arrived; loading until then, unless error says why none can.
//   initialize() does nothing: the join starts with the singleton.
//
// ── Usage ─────────────────────────────────────────────────────────────────────
//   Repeater { model: VirtualDesktops.desktops }  — one item per desktop
//   VirtualDesktops.switchTo(3)                   — show desktop 3
Singleton {
    id: root

    readonly property string unit: "desktops"

    // ── Lifecycle ─────────────────────────────────────────────────────────────
    readonly property bool ready: _record !== null
    readonly property bool loading: !ready && error === ""
    readonly property string error: join.error
    readonly property bool available: _record ? _record.available === true : false
    readonly property string reason: _record && !_record.available && _record.reason ? _record.reason : ""

    function initialize(): void {}

    // ── The record ────────────────────────────────────────────────────────────
    property var _record: null

    readonly property int count: available ? (_record.count || 0) : 0
    readonly property int active: {
        if (!available)
            return 0;
        const main = (_record.groups || []).find(g => g.name === "main");
        const a = main ? main.active : _record.active;
        return a || 0;
    }
    readonly property var desktops: {
        if (!available)
            return [];
        const a = root.active;
        return (_record.desktops || []).slice().sort((x, y) => x.index - y.index).map(d => ({
            index: d.index,
            name: d.name || "",
            windows: d.windows || 0,
            occupied: (d.windows || 0) > 0,
            active: d.index === a,
            properties: d.properties || {},
            runtime: d.runtime || [],
            scratchpads: d.scratchpads || []
        }));
    }
    readonly property var current: desktops.find(d => d.active) ?? null
    readonly property var profile: available && _record.profile ? _record.profile : null
    readonly property var profiles: available && _record.profiles ? _record.profiles : []
    readonly property int min: available ? (_record.min ?? count) : 0
    readonly property int max: available ? (_record.max ?? count) : 0
    readonly property var dynamic: available && _record.dynamic ? _record.dynamic : null
    readonly property bool canCreate: available && dynamic === null && count < max
    readonly property bool canDestroy: available && dynamic === null && count > min
    readonly property var session: available && _record.session ? _record.session : null
    readonly property int pending: session ? (session.pending || 0) : 0
    readonly property var lid: available && _record.lid ? _record.lid : null
    readonly property bool editing: available && _record.editing === true
    readonly property var slots: {
        if (!available)
            return [];
        const groups = _record.groups || [];
        return (_record.slots || []).slice().sort((x, y) => x.slot - y.slot).map(s => {
            const g = s.static ? null : groups.find(g => g.name === s.group);
            return {
                slot: s.slot,
                connector: s.connector || "",
                output: s.output || "",
                group: s.group || "",
                static: s.static === true,
                desktop: g ? (g.active || 0) : 0,
                wallpaper: s.wallpaper || null,
                scratchpad: s.scratchpad || null
            };
        });
    }
    readonly property var scratchpads: available && _record.scratchpads ? _record.scratchpads : []
    readonly property var sticky: available && _record.sticky ? _record.sticky : []

    // ── Desktop changes ───────────────────────────────────────────────────────
    signal switched(int desktop)

    property int _seen: 0
    onActiveChanged: {
        if (root._seen > 0 && root.active > 0)
            root.switched(root.active);
        root._seen = root.active;
    }

    // ── Commands ──────────────────────────────────────────────────────────────
    function _command(type: string, payload: var): void {
        if (!Yoke.attached || !available)
            return;
        Yoke.link.command(unit, type, JSON.stringify(payload), null,
                          refusal => console.warn("desktops: " + type + " refused: " + refusal.code));
    }

    function switchTo(desktop: int): void { _command("desktops.switch", { "desktop": desktop }) }
    function next(): void { _command("desktops.switch", { "desktop": "next" }) }
    function prev(): void { _command("desktops.switch", { "desktop": "prev" }) }
    function rename(desktop: int, name: string): void { _command("desktops.rename", { "desktop": desktop, "name": name }) }
    function moveWindowTo(desktop: int, follow: bool): void { _command("desktops.window.move", { "desktop": desktop, "follow": follow }) }
    function setProfile(name: string): void { _command("desktops.profile.set", { "profile": name }) }
    function createDesktop(name: string): void { _command("desktops.create", name !== "" ? { "name": name } : {}) }
    function destroyDesktop(desktop: int): void { _command("desktops.destroy", { "desktop": desktop }) }
    function forgetPlaces(): void { _command("desktops.session", { "action": "forget" }) }
    function setLid(state: string): void { _command("desktops.lid", { "state": state }) }
    function editLayout(): void { _command("desktops.layout", { "action": "edit" }) }
    function cancelLayout(): void { _command("desktops.layout", { "action": "cancel" }) }
    // ── Layouts ───────────────────────────────────────────────────────────────
    // Those a desktop can be given, in the order cycleLayout() goes through them.
    readonly property var layouts: ["dwindle", "master", "scrolling", "monocle"]
    // Hyprland's own layout (general:layout), what a desktop with none of its own uses; read once.
    property string baseLayout: "dwindle"
    Process {
        running: true
        command: ["hyprctl", "-j", "getoption", "general:layout"]
        stdout: StdioCollector {
            onStreamFinished: {
                const v = Yoke.json(this.text);
                if (v && typeof v.str === "string" && v.str !== "")
                    root.baseLayout = v.str;
            }
        }
    }
    function layoutOf(desktop: int): string {
        const d = root.desktops.find(e => e.index === desktop);
        return d?.properties?.layout || root.baseLayout;
    }
    function cycleLayout(desktop: int, step: int): void {
        if (desktop < 1)
            return;
        const i = root.layouts.indexOf(root.layoutOf(desktop));
        const n = root.layouts.length;
        root.setProperties(desktop, { "layout": root.layouts[((i < 0 ? 0 : i + step) % n + n) % n] });
    }

    function setProperties(desktop: int, props: var): void {
        _command("desktops.properties.set", { "desktop": desktop, "properties": props })
    }
    function resetProperties(desktop: int, fields: var): void {
        _command("desktops.properties.reset", fields.length > 0 ? { "desktop": desktop, "fields": fields } : { "desktop": desktop })
    }
    function toggleScratchpad(name: string): void { _command("desktops.scratchpad", { "action": "toggle", "name": name }) }
    function moveToScratchpad(name: string, address: string): void {
        _command("desktops.scratchpad", address !== "" ? { "action": "move", "name": name, "window": address }
                                                       : { "action": "move", "name": name })
    }
    function setSticky(address: string, on: bool): void {
        const action = on ? "on" : "off"
        _command("desktops.sticky", address !== "" ? { "action": action, "window": address } : { "action": action })
    }

    function capture(name: string, done: var): void {
        if (!Yoke.attached || !available) {
            done({ "error": Translation.tr("Virtual desktops unavailable") });
            return;
        }
        Yoke.link.ask(unit, "desktops.capture", JSON.stringify({ "name": name }), answer => {
            const a = Yoke.json(answer);
            done(a && typeof a.text === "string" ? { "text": a.text, "lines": a.lines || [], "warnings": a.warnings || [] }
                                                 : { "error": "desktops.capture: an answer this shell does not read" });
        }, refusal => done({ "error": refusal.message || refusal.code }));
    }

    StreamJoin {
        id: join

        unit: root.unit
        stream: "desktops.status"
        onValue: v => root._record = v
    }
}
