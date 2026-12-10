pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io

// The battery, from the unit power of the shell's application: its stream power.status, every change and
// none lost, and its question power.status for the present; while the power page is open, its stream
// power.devices — every battery UPower knows, a phone's and a mouse's too — and the profiles. Its commands
// set the profile and the charge limit; its question power.history gives the charge or the rate over a
// span. Nothing here speaks to UPower.
//
// ── Properties ────────────────────────────────────────────────────────────────
//   present        — false when no battery is detected (desktop/VM)
//   percent        — charge level [0–100]
//   status         — "Charging" | "Discharging" | "Full" | "Empty" | "Unknown"
//   charging       — true when status is Charging
//   full           — true when status is Full
//   onBattery      — the host runs on its battery
//   powerNow       — current power draw/charge rate in watts
//   healthPercent  — what the battery holds against new, 0–100; 100 where the battery does not say
//   cycles         — charge cycles, -1 where the battery does not say
//   timeToEmpty    — estimated minutes remaining while discharging (-1 = unknown)
//   timeToFull     — estimated minutes until full while charging  (-1 = unknown)
//   warning        — UPower's level: "none" | "discharging" | "low" | "critical" | "action"
//   chargeLimit    — {supported, enabled, start, end} of the host's own battery, or null
//   hasHistory     — UPower keeps the battery's history
//   profile        — the power profile, "" without a profile daemon
//   profiles       — the profiles the host offers; [] without a daemon
//   saverOnBattery — power-saver put on when the host goes on battery, the profile before put back after
//   devices        — every device UPower knows, while the power page is open
//   lastError      — the last command's failure
//
// ── Functions ─────────────────────────────────────────────────────────────────
//   setProfile(name), setChargeLimit(on), history(kind, seconds, done(points))
Singleton {
    id: root

    readonly property string unit: "power"

    // ── Lifecycle ─────────────────────────────────────────────────────────────
    readonly property bool ready: _status !== null
    readonly property bool loading: !ready && error === ""
    readonly property string error: join.error
    property string lastError: ""

    function initialize(): void {}

    // ── Public state ──────────────────────────────────────────────────────────
    readonly property var _battery: _status ? _status.battery : null

    readonly property bool present: _battery !== null && _battery !== undefined
    readonly property int percent: present ? Math.round(_battery.percentage) : 0
    readonly property bool onBattery: _status ? _status.on_battery : false

    readonly property string status: {
        if (!present)
            return "Unknown";
        switch (_battery.state) {
        case "charging":
        case "pending-charge":
            return "Charging";
        case "discharging":
        case "pending-discharge":
            return "Discharging";
        case "fully-charged":
            return "Full";
        case "empty":
            return "Empty";
        default:
            return "Unknown";
        }
    }

    readonly property bool charging: status === "Charging"
    readonly property bool full: status === "Full"

    readonly property real powerNow: present && _battery.energy_rate !== undefined ? Math.abs(_battery.energy_rate) : 0.0
    readonly property int healthPercent: present && _battery.capacity > 0 ? Math.round(_battery.capacity) : 100
    readonly property int cycles: present && _battery.cycles !== null && _battery.cycles !== undefined ? _battery.cycles : -1
    readonly property string warning: present ? (_battery.warning_level ?? "none") : "none"
    readonly property var chargeLimit: present && _battery.charge_limit ? _battery.charge_limit : null
    readonly property bool hasHistory: present && !!_battery.has_history

    // power reports seconds; 0 means unknown.
    readonly property int timeToEmpty: present && status === "Discharging" && _battery.time_to_empty > 0
        ? Math.round(_battery.time_to_empty / 60) : -1
    readonly property int timeToFull: present && status === "Charging" && _battery.time_to_full > 0
        ? Math.round(_battery.time_to_full / 60) : -1

    readonly property string profile: _status && _status.profile ? _status.profile : ""
    property var profiles: []
    property string profilesNote: ""
    property var devices: []

    // The host's own battery, as power.devices states it whole: its energy, voltage and technology.
    readonly property var own: present && _battery.device ? (devices.find(d => d.id === _battery.device) ?? null) : null

    function setProfile(name: string): void {
        root._command("power.profile.set", { "profile": name });
    }

    // The next profile the host offers, from saver to performance and round again.
    function cycleProfile(): void {
        const order = ["power-saver", "balanced", "performance"].filter(p => profiles.includes(p));
        if (order.length === 0)
            return;
        setProfile(order[(order.indexOf(profile) + 1) % order.length]);
    }

    // ── Power saver on battery ────────────────────────────────────────────────
    // Kept in ~/.local/state/yk-qshell/power.json: on battery the profile turns to power-saver, and back to
    // the one before when the host is plugged in again — unless the person chose another meanwhile.
    property alias saverOnBattery: kept.saverOnBattery
    function setSaverOnBattery(on: bool): void { kept.saverOnBattery = on }
    // The profile before the saver was put on; "" while the saver was not put on here.
    property string _before: ""

    function _supplyChanged(): void {
        if (!ready || !saverOnBattery || !profiles.includes("power-saver"))
            return;
        if (onBattery && profile !== "power-saver" && profile !== "") {
            _before = profile;
            setProfile("power-saver");
        } else if (!onBattery && _before !== "") {
            if (profile === "power-saver")
                setProfile(_before);
            _before = "";
        }
    }
    onOnBatteryChanged: _supplyChanged()

    FileView {
        path: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/yk-qshell/power.json"
        watchChanges: true
        onFileChanged: reload()
        onAdapterUpdated: writeAdapter()
        printErrors: false
        JsonAdapter {
            id: kept
            property bool saverOnBattery: false
        }
    }

    function setChargeLimit(on: bool): void {
        root._command("power.charge-limit.set", { "enabled": on });
    }

    // The charge ("charge", percent) or the rate ("rate", watts) over the last `seconds`, oldest first, to
    // `done(points)` with [{at, value, state}]; [] where there is none.
    function history(kind: string, seconds: int, done: var): void {
        Yoke.link.ask(unit, "power.history", JSON.stringify({ "kind": kind, "seconds": seconds, "points": 150 }), answer => {
            const v = Yoke.json(answer);
            done(v && v.points ? v.points : []);
        }, refusal => done([]));
    }

    // ── Internals ─────────────────────────────────────────────────────────────
    property var _status: null

    function _command(type: string, payload: var): void {
        root.lastError = "";
        Yoke.link.command(unit, type, JSON.stringify(payload), ack => {
            if (ack.outcome === "OUTCOME_FAILED")
                root.lastError = ack.line;
            if (type === "power.profile.set")
                root._askProfiles();
        }, refusal => {
            root.lastError = refusal.message || refusal.code;
        });
    }

    function _askProfiles(): void {
        Yoke.link.ask(unit, "power.profiles", "{}", answer => {
            const v = Yoke.json(answer);
            root.profiles = v && v.available ? v.available : [];
            root.profilesNote = v && v.degraded ? v.degraded : "";
        }, refusal => {
            root.profiles = [];
            root.profilesNote = "";
        });
    }

    // The power page is open: every device flows, and the profiles are asked.
    // Told by the power page (PowerPanel) while it is shown.
    property bool pageShown: false
    readonly property bool _wanted: root.pageShown
    on_WantedChanged: if (_wanted) _askProfiles()

    StreamJoin {
        id: join

        unit: root.unit
        stream: "power.status"
        onValue: v => root._status = v
    }

    StreamJoin {
        unit: root.unit
        stream: "power.devices"
        wanted: root._wanted
        onValue: v => root.devices = v.devices ?? []
    }

    Connections {
        target: Yoke
        function onAttachedChanged(): void {
            if (Yoke.attached)
                root._askProfiles();
        }
    }
}
