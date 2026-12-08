pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io

// The host's storage, from the unit storage of the shell's application (the Plugin com.yoke.storage, over
// UDisks2): every drive and block device, joined to its stream; the free space of every filesystem while the
// manager shows it; a drive's health on demand; and the commands that mount, unmount, unlock, lock, eject,
// power off and format. Nothing here speaks to UDisks2.
//
// ── Properties ────────────────────────────────────────────────────────────────
//   ready        — the devices are held
//   drives       — [{id, vendor, model, serial, size, rotational, removable, media_available, media, bus,
//                    ejectable, can_power_off, device, failing}]
//   devices      — [{path, name, size, kind, usage, fstype, label, uuid, partition_table, partition_type,
//                    parent, drive, mountpoints, read_only, removable, hint_system, cleartext, backing_file}]
//   removable    — the drives a person plugs in and takes out: removable, ejectable or on USB, with media
//   filesystems  — [{device, mountpoint, mountpoints, fstype, total, used, free, free_percent, read_only}],
//                  while `usageWanted`
//   busy         — the device a command is on, "" while none is
//   disksIo      — [{device, read_bps, write_bps, read_iops, write_iops, busy_percent, in_flight}], each
//                  whole disk — no partition, no device-mapper over one —, a reading every 2 s
//   readBps, writeBps — their sum, bytes a second
//   readHistory, writeHistory — the sums, the oldest first, kept five minutes from the shell's start;
//                  ioSampled() after every reading. The arrays grow in place and do not notify
//   lastError    — the last command's failure; `lastDone` its success
//
// ── Functions ─────────────────────────────────────────────────────────────────
//   mount(path), unmount(path), unlock(path, passphrase), lock(path), eject(driveId), powerOff(driveId),
//   open(path) — mounts where it must, then opens the mountpoint in the file manager
//   plan(action, path, extra, done(plan | null, why)), format(path, fstype, label, plan)
//   health(done([…])), volumes(driveId), drive(id), device(path), fs(path)
Singleton {
    id: root

    readonly property string unit: "storage"

    readonly property bool ready: _snapshot !== null
    readonly property string error: join.error
    property string lastError: ""
    property string lastDone: ""
    property string busy: ""

    // The manager shows the free space: it flows while it does.
    property bool usageWanted: false

    function initialize(): void {}

    // ── Disk I/O ──────────────────────────────────────────────────────────────
    // A partition is counted in its disk, and a device-mapper device in what it sits on: only whole disks
    // are summed, so no byte counts twice.
    readonly property var disksIo: {
        const all = _io ? (_io.devices ?? []) : []
        const name = d => d.device.replace("/dev/", "")
        return all.filter(d => !name(d).startsWith("dm-")
                               && !all.some(o => o !== d && name(d).startsWith(name(o))))
    }
    readonly property real readBps: disksIo.reduce((a, d) => a + (d.read_bps ?? 0), 0)
    readonly property real writeBps: disksIo.reduce((a, d) => a + (d.write_bps ?? 0), 0)
    readonly property int ioHistoryLength: 150
    property var readHistory: []
    property var writeHistory: []
    signal ioSampled()
    property var _io: null

    function _keepIo(list: var, value: real): void {
        list.push(value)
        if (list.length > ioHistoryLength)
            list.splice(0, list.length - ioHistoryLength)
    }

    readonly property var drives: _snapshot ? (_snapshot.drives ?? []) : []
    readonly property var devices: _snapshot ? (_snapshot.devices ?? []) : []
    readonly property var filesystems: _usage ? (_usage.filesystems ?? []) : []

    readonly property var removable: root.drives.filter(d => root.isRemovable(d) && d.media_available)

    function isRemovable(d: var): bool {
        return !!d && (d.removable || d.ejectable || d.bus === "usb" || d.bus === "sdio")
    }

    function drive(id: string): var { return root.drives.find(d => d.id === id) ?? null }
    function device(path: string): var { return root.devices.find(d => d.path === path) ?? null }
    // The filesystem's space of a device, where it is mounted.
    function fs(path: string): var { return root.filesystems.find(f => f.device === path) ?? null }

    // The volumes of a drive a person deals with, in order: its partitions, or the disk itself where it has
    // none; an unlocked container's cleartext device stands in for it.
    function volumes(driveId: string): var {
        const own = root.devices.filter(d => d.drive === driveId)
        const parts = own.filter(d => d.kind === "partition")
        const shown = parts.length > 0 ? parts : own.filter(d => d.kind === "disk" && (d.usage || d.mountpoints.length > 0))
        return shown.sort((a, b) => a.path.localeCompare(b.path, undefined, { numeric: true }))
    }

    // Devices on no drive a person would name: loops with a file behind them, mapped devices of their own.
    readonly property var others: root.devices.filter(d => !d.drive && !d.parent && (d.kind === "loop" ? !!d.backing_file : d.kind !== "crypt"))

    function mount(path: string): void { root._command("storage.mount", { "device": path }, path) }
    function unmount(path: string): void { root._command("storage.unmount", { "device": path }, path) }
    function lock(path: string): void { root._command("storage.lock", { "device": path }, path) }
    function eject(driveId: string): void { root._onDrive("storage.eject", driveId) }
    function powerOff(driveId: string): void { root._onDrive("storage.power-off", driveId) }

    // The passphrase goes in the command and is kept nowhere here.
    function unlock(path: string, passphrase: string): void {
        root._command("storage.unlock", { "device": path, "passphrase": passphrase }, path)
    }

    // A format is carried out only as planned: `plan` is the digest storage.plan answered.
    function format(path: string, fstype: string, label: string, plan: string): void {
        const p = { "device": path, "fstype": fstype, "plan": plan, "confirm": path }
        if (label !== "")
            p.label = label
        root._command("storage.format", p, path)
    }

    // What `action` would do to `path`, read fresh: {text, digest, allowed, warnings, blockers, …}.
    function plan(action: string, path: string, extra: var, done: var): void {
        const p = Object.assign({ "action": action, "device": path }, extra ?? {})
        Yoke.link.ask(unit, "storage.plan", JSON.stringify(p),
                      answer => done(Yoke.json(answer), ""),
                      refusal => done(null, refusal.message || refusal.code))
    }

    // Every drive's health: [{drive, available, reason, source, passed, temperature_c, power_on_hours, bad_sectors}].
    function health(done: var): void {
        Yoke.link.ask(unit, "storage.health", "{}", answer => {
            const v = Yoke.json(answer)
            done(v ? (v.health ?? []) : [])
        }, refusal => done([]))
    }

    // Opens a filesystem in the file manager, mounting it first where it is not.
    function open(path: string): void {
        const d = root.device(path)
        if (!d)
            return
        if (d.mountpoints.length > 0) {
            root._show(d.mountpoints[0])
            return
        }
        root._openAfterMount = path
        root.mount(path)
    }

    property var _snapshot: null
    property var _usage: null
    property string _openAfterMount: ""

    function _show(dir: string): void {
        opener.command = ["xdg-open", dir]
        opener.running = true
    }

    function _onDrive(type: string, driveId: string): void {
        root._command(type, { "device": (root.drive(driveId) ?? {}).device ?? driveId }, driveId)
    }

    function _command(type: string, payload: var, on: string): void {
        root.lastError = ""
        root.lastDone = ""
        root.busy = on
        Yoke.link.command(unit, type, JSON.stringify(payload), ack => {
            root.busy = ""
            if (ack.outcome === "OUTCOME_FAILED") {
                root.lastError = ack.line
                root._openAfterMount = ""
                return
            }
            root.lastDone = ack.line
            // "/dev/sdb1 mounted at /run/media/…": what was mounted to be opened is opened.
            const at = ack.line.indexOf(" mounted at ")
            if (type === "storage.mount" && root._openAfterMount === on && at >= 0)
                root._show(ack.line.substring(at + 12))
            root._openAfterMount = ""
        }, refusal => {
            root.busy = ""
            root._openAfterMount = ""
            root.lastError = refusal.message || refusal.code
        })
    }

    Process { id: opener }

    StreamJoin {
        id: join

        unit: root.unit
        stream: "storage.devices"
        onValue: v => root._snapshot = v
    }

    StreamJoin {
        unit: root.unit
        stream: "storage.usage"
        wanted: root.usageWanted
        onValue: v => root._usage = v
    }

    // Always flowing, so that the graphs show the minutes before they open: a read of /proc/diskstats
    // every 2 s. The first reading has nothing to be measured from, and says no rates.
    StreamJoin {
        unit: root.unit
        stream: "storage.io"
        onValue: v => {
            if (v.interval_ms === null || v.interval_ms === undefined)
                return
            root._io = v
            root._keepIo(root.readHistory, root.readBps)
            root._keepIo(root.writeHistory, root.writeBps)
            root.ioSampled()
        }
    }
}
