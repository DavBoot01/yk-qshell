pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell

// Bluetooth, from the unit bluetooth of the shell's application: the adapter, the devices connected and a
// pairing waiting for the person from its stream and question bluetooth.status, every change and none
// lost; the devices known and those in range, from bluetooth.devices and bluetooth.scan, flowing only
// while the Bluetooth tab of the right panel or the Bluetooth manager is open — the adapter discovers only
// while the scan flows.
//
// Pairing asks the person: when BlueZ needs a PIN, a passkey or a confirmation, the status carries
// `pairing` until it is answered with answerPairing(), or rejected by the Plugin after 60 s.
//
// Files, from the Plugin 0.4.0, through BlueZ's obexd: sendFiles() names the paths, a file a device offers
// waits in the status under `offers` until answerOffer(), or is refused by the Plugin after 60 s. The
// transfers flow from bluetooth.transfers while the manager is open or one of them is in flight.
//
// ── Properties ────────────────────────────────────────────────────────────────
//   available      — an adapter is there
//   powered        — the adapter is on
//   adapter        — {id, address, alias, powered, discovering, pairable, discoverable,
//                    discoverable_timeout} or null; the last two from the Plugin 0.3.0
//   adapterName    — the name the system gave the adapter, from bluetooth.adapters; "" until read
//   connected      — [{address, alias, icon, battery}] the devices connected
//   devices        — the paired devices, connected first: each {address, alias, icon, paired, trusted,
//                    blocked, connected, rssi, battery} and, from the Plugin 0.3.0, {name, class,
//                    address_type, legacy_pairing, tx_power, modalias, services: [{uuid, name}]}
//   discovered     — devices in range not paired, strongest first, as a device of `devices`
//   pairing        — {request_id, address, alias, kind, passkey?, pin?, answers} or null
//   files          — files can move: the Plugin found obexd
//   offers         — [{request_id, transfer_id, address, alias, name, size}] files offered, waiting
//   transfers      — [{transfer_id, direction, address, alias, name, size, transferred, status, path}],
//                    the newest first; status is queued, active, suspended, complete, error or cancelled
//   moving         — how many transfers are in flight
//   busy           — the address a command is being carried out on; "" when idle
//   lastError      — the last command's failure; "" when none
//
// ── API ───────────────────────────────────────────────────────────────────────
//   setPowered(on), connect(address), disconnect(address), pair(address), forget(address)
//   cancelPairing(address)        — give up a pairing in flight
//   connectService(address, name), disconnectService(address, name) — one service alone: "a2dp-sink", …
//   rename(address, alias)        — "" gives back the name the device states
//   setTrusted(address, on), setBlocked(address, on)
//   setAdapter(change)            — {alias?, discoverable?, discoverable_timeout?, pairable?}
//   device(address)               — the device of that address, paired or in range; null when unknown
//   answerPairing(accept, code)   — code is the PIN or the passkey where the kind asks for one
//   sendFiles(address, paths)     — absolute paths on this host
//   cancelTransfer(transferId), answerOffer(requestId, accept)
//   showFile(path)                — opens the folder holding a file received
Singleton {
    id: root

    readonly property string unit: "bluetooth"

    property var _status: null
    property var _devices: []
    property var _inRange: []

    readonly property bool available: _status !== null && _status.adapter !== null && _status.adapter !== undefined
    readonly property bool powered: available && _status.adapter.powered
    readonly property var adapter: available ? _status.adapter : null
    property string adapterName: ""
    readonly property var connected: _status ? (_status.connected ?? []) : []
    readonly property var pairing: _status ? (_status.pairing ?? null) : null
    readonly property var devices: _devices.filter(d => d.paired)
        .sort((a, b) => a.connected !== b.connected ? (a.connected ? -1 : 1) : a.alias.localeCompare(b.alias))
    readonly property var discovered: _inRange.filter(d => !d.paired)
        .sort((a, b) => (b.rssi ?? -200) - (a.rssi ?? -200))

    readonly property bool files: _status ? (_status.files ?? false) : false
    readonly property var offers: _status ? (_status.offers ?? []) : []
    property var _transfers: []
    readonly property var transfers: _transfers.slice().reverse()
    readonly property int moving: _transfers.filter(t => !_ended(t)).length
    // How far the transfers in flight have gone, 0 to 1, over the bytes of them all; -1 when none is.
    readonly property real progress: {
        const going = _transfers.filter(t => !_ended(t));
        if (going.length === 0)
            return -1;
        const size = going.reduce((n, t) => n + (t.size || 0), 0);
        return size > 0 ? Math.min(1, going.reduce((n, t) => n + (t.transferred || 0), 0) / size) : 0;
    }
    // Whether something is being received, rather than only sent.
    readonly property bool receiving: _transfers.some(t => !_ended(t) && t.direction === "in")

    // A device offers a file, seen for the first time: {request_id, transfer_id, address, alias, name, size}.
    signal offered(var offer)
    // A transfer came to its end: a transfer as the list holds it, its status complete, error or cancelled.
    signal ended(var transfer)

    property string busy: ""
    property string lastError: ""

    // ── Lifecycle ─────────────────────────────────────────────────────────────
    readonly property bool ready: _status !== null
    readonly property bool loading: !ready && error === ""
    readonly property string error: status.error

    function initialize(): void {}

    // ── API ───────────────────────────────────────────────────────────────────
    function setPowered(on: bool): void {
        _command("bluetooth.power", { "on": on }, "");
    }
    function connect(address: string): void {
        _command("bluetooth.connect", { "address": address }, address);
    }
    function disconnect(address: string): void {
        _command("bluetooth.disconnect", { "address": address }, address);
    }
    function pair(address: string): void {
        _command("bluetooth.pair", { "address": address }, address);
    }
    function forget(address: string): void {
        _command("bluetooth.forget", { "address": address }, address);
    }
    function cancelPairing(address: string): void {
        _command("bluetooth.pair.cancel", { "address": address }, "");
    }
    function connectService(address: string, name: string): void {
        _command("bluetooth.connect", { "address": address, "profile": name }, address);
    }
    function disconnectService(address: string, name: string): void {
        _command("bluetooth.disconnect", { "address": address, "profile": name }, address);
    }
    function rename(address: string, alias: string): void {
        _command("bluetooth.device.set", { "address": address, "alias": alias }, "");
    }
    function setTrusted(address: string, on: bool): void {
        _command("bluetooth.device.set", { "address": address, "trusted": on }, "");
    }
    function setBlocked(address: string, on: bool): void {
        _command("bluetooth.device.set", { "address": address, "blocked": on }, "");
    }
    function setAdapter(change: var): void {
        _command("bluetooth.adapter.set", change, "");
    }
    function device(address: string): var {
        return root._devices.find(d => d.address === address)
            ?? root._inRange.find(d => d.address === address) ?? null;
    }
    // The code goes back in the command's payload and is kept nowhere here.
    function answerPairing(accept: bool, code: string): void {
        const p = root.pairing;
        if (!p)
            return;
        const answer = { "request_id": p.request_id, "accept": accept };
        if (accept && p.kind === "pin")
            answer.pin = code;
        else if (accept && p.kind === "passkey")
            answer.passkey = parseInt(code, 10);
        _command("bluetooth.pairing.answer", answer, "");
    }

    function sendFiles(address: string, paths: var): void {
        if (paths.length === 0)
            return;
        _command("bluetooth.send", { "address": address, "files": paths }, "");
    }
    function cancelTransfer(transferId: string): void {
        _command("bluetooth.transfer.cancel", { "transfer_id": transferId }, "");
    }
    function answerOffer(requestId: string, accept: bool): void {
        _command("bluetooth.transfer.answer", { "request_id": requestId, "accept": accept }, "");
    }
    function showFile(path: string): void {
        Quickshell.execDetached(["xdg-open", path.substring(0, path.lastIndexOf("/")) || "/"]);
    }

    function _ended(t: var): bool {
        return t.status === "complete" || t.status === "error" || t.status === "cancelled";
    }

    function _command(type: string, payload: var, address: string): void {
        root.busy = address;
        root.lastError = "";
        Yoke.link.command(unit, type, JSON.stringify(payload), ack => {
            // `accepted` means it is still running: what it came to is in the status and the devices.
            if (ack.outcome !== "OUTCOME_ACCEPTED")
                root.busy = "";
            if (ack.outcome === "OUTCOME_FAILED")
                root.lastError = ack.line;
        }, refusal => {
            root.busy = "";
            root.lastError = refusal.message || refusal.code;
        });
    }

    // The page or the manager is open: the known devices flow, and the adapter discovers.
    // Told by the views: the manager (BluetoothManager) and the Bluetooth page (BluetoothPanel) are shown.
    property bool managerShown: false
    property bool pageShown: false
    readonly property bool _manager: root.managerShown
    // The offers and transfers already told, so that each is told once.
    property var _toldOffers: ({})
    property var _toldEnded: ({})
    property bool _transfersKnown: false

    onOffersChanged: {
        const told = {};
        for (const o of root.offers) {
            told[o.request_id] = true;
            if (!root._toldOffers[o.request_id])
                root.offered(o);
        }
        root._toldOffers = told;
    }

    readonly property bool _wanted: root._manager || root.pageShown

    // The adapter's own name, which its alias stands for: read once the manager opens, where it is shown.
    on_ManagerChanged: if (root._manager && root.adapterName === "")
        Yoke.link.ask(unit, "bluetooth.adapters", "{}", answer => {
            const a = (Yoke.json(answer)?.adapters ?? [])[0];
            root.adapterName = a && a.name ? a.name : "";
        }, () => {});

    StreamJoin {
        id: status

        unit: root.unit
        stream: "bluetooth.status"
        onValue: v => {
            root._status = v;
            if (root.busy !== "" && (v.connected ?? []).some(d => d.address === root.busy))
                root.busy = "";
        }
    }

    StreamJoin {
        unit: root.unit
        stream: "bluetooth.transfers"
        // Always, while the Plugin can move files: a frame comes only when a transfer moves, and the bar
        // shows the transfers in flight.
        wanted: root.files
        onValue: v => {
            const list = v.transfers ?? [];
            const told = {};
            for (const t of list) {
                if (!root._ended(t))
                    continue;
                told[t.transfer_id] = true;
                // What had ended before the shell first saw the list is not news.
                if (root._transfersKnown && !root._toldEnded[t.transfer_id])
                    root.ended(t);
            }
            root._toldEnded = told;
            root._transfersKnown = true;
            root._transfers = list;
        }
    }

    StreamJoin {
        unit: root.unit
        stream: "bluetooth.devices"
        wanted: root._wanted
        onValue: v => root._devices = v.devices ?? []
    }

    StreamJoin {
        unit: root.unit
        stream: "bluetooth.scan"
        question: "bluetooth.devices"
        wanted: root._wanted && root.powered
        onValue: v => root._inRange = v.devices ?? []
    }

    // A pair or a connect still running ends in the devices: clear the marker when it does.
    onDevicesChanged: if (root.busy !== "" && root._devices.some(d => d.address === root.busy && (d.paired || d.connected)))
        root.busy = ""
}
