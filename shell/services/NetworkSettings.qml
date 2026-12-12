pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell

// NetworkSettings — the network manager's whole, from the unit network of the shell's application, for the
// network manager in the middle of the screen and the Wi-Fi page of the right panel: every device with its
// state, the radios, the saved profiles and their settings, what this account may do, and what the manager
// said lately. Its stream network.devices flows while either is open; the rest is asked when they open, and
// again when the devices change. Nothing here speaks to NetworkManager.
//
// ── Properties ────────────────────────────────────────────────────────────────
//   devices       — [{name, kind, state, mac, driver, mtu, connection, connection_uuid, ip4, ip6, gw, dns,
//                    speed_mbps, managed, autoconnect, ssid}] — the loopback left out
//   radios        — {networking, wifi, wifi_hardware, wwan, wwan_hardware, connectivity} or null
//   profiles      — [{uuid, id, kind, ssid, security, autoconnect, last_used_unix, active_on}], the active
//                   first, then the last used
//   permissions   — [{action, result}]
//   activity      — the last 50 things the manager said: [{at, line, severity}], the newest first
//   busy          — a command is on its way
//   lastError     — the last command's failure; lastDone — its success
//
// ── Functions ─────────────────────────────────────────────────────────────────
//   refresh(), setRadio(radio, on), deviceUp(name), deviceDown(name), activate(uuid, device),
//   deactivate(uuid), forget(uuid), update(uuid, patch), profile(uuid, done(settings)),
//   join(ssid, security, password, hidden), hotspotStart(ssid, password, band), hotspotStop(),
//   applyEthernet(device, ipv4)
Singleton {
    id: root

    readonly property string unit: "network"

    property var devices: []
    property var radios: null
    property var profiles: []
    property var permissions: []
    property var activity: []
    property bool busy: false
    // The manager's view: "devices" | "wifi" | "profiles" | "hotspot" | "activity" | "permissions"; kept
    // between openings.
    property string view: "devices"
    // Told by the views: the manager (NetworkMenu) is open, the Wi-Fi page (WiFiPanel) shown.
    property bool managerOpen: false
    property bool wifiPageShown: false
    // Told by the control centre: it shows, its Wi-Fi switch wants the radios.
    property bool controlShown: false
    property string lastError: ""
    property string lastDone: ""

    readonly property string error: devicesJoin.error

    function initialize(): void {}

    // The manager open, the Wi-Fi page or the control centre: the devices flow.
    readonly property bool wanted: managerOpen || wifiPageShown || controlShown
    onWantedChanged: if (wanted) refresh()

    function refresh(): void {
        if (!Yoke.attached)
            return
        Yoke.link.ask(unit, "network.radios", "{}", a => root.radios = Yoke.json(a), r => root.radios = null)
        root._askProfiles()
        Yoke.link.ask(unit, "network.permissions", "{}", a => root.permissions = Yoke.json(a)?.permissions ?? [], r => {})
    }

    function setRadio(radio: string, on: bool): void { root._command("network.radio.set", { "radio": radio, "enabled": on }) }
    function deviceUp(name: string): void { root._command("network.device.connect", { "device": name }) }
    function deviceDown(name: string): void { root._command("network.device.disconnect", { "device": name }) }
    function activate(uuid: string, device: string): void {
        const p = { "uuid": uuid }
        if (device) p.device = device
        root._command("network.profiles.activate", p)
    }
    function deactivate(uuid: string): void { root._command("network.profiles.deactivate", { "uuid": uuid }) }

    // ── VPN ───────────────────────────────────────────────────────────────────
    // The VPN and WireGuard profiles, asked at attach and whenever the network says something happened,
    // so that the bar knows one is up with nothing open.
    readonly property var vpns: profiles.filter(p => p.kind === "vpn" || p.kind === "wireguard")
    readonly property var vpnActive: vpns.find(p => !!p.active_on) ?? null
    // The file picker shown in the manager, to import a VPN's file.
    property bool importing: false

    function toggleVpn(uuid: string): void {
        const p = vpns.find(v => v.uuid === uuid)
        if (!p)
            return
        if (p.active_on)
            deactivate(uuid)
        else
            activate(uuid, "")
    }
    // By its name, for the IPC.
    function toggleVpnNamed(name: string): void {
        const p = vpns.find(v => v.id === name) ?? (name === "" ? vpns[0] : null)
        if (p)
            toggleVpn(p.uuid)
    }
    // A WireGuard .conf or an OpenVPN .ovpn made a profile.
    function importVpn(path: string): void { root._command("network.vpn.import", { "path": path }) }

    function _askProfiles(): void {
        Yoke.link.ask(unit, "network.profiles", "{}", a => {
            const ps = Yoke.json(a)?.profiles ?? []
            root.profiles = ps.sort((x, y) => (!!y.active_on - !!x.active_on) || ((y.last_used_unix ?? 0) - (x.last_used_unix ?? 0)))
        }, r => {})
    }
    function forget(uuid: string): void { root._command("network.profiles.forget", { "uuid": uuid }) }
    function update(uuid: string, patch: var): void { root._command("network.profiles.update", Object.assign({ "uuid": uuid }, patch)) }
    function join(ssid: string, security: string, password: string, hidden: bool): void {
        const p = { "ssid": ssid, "security": security, "hidden": hidden }
        if (password !== "") p.password = password
        root._command("network.wifi.connect", p)
    }
    function hotspotStart(ssid: string, password: string, band: string): void {
        root._command("network.wifi.hotspot.start", { "ssid": ssid, "password": password, "band": band })
    }
    function hotspotStop(): void { root._command("network.wifi.hotspot.stop", {}) }
    function applyEthernet(device: string, ipv4: var): void { root._command("network.ethernet.apply", { "device": device, "ipv4": ipv4 }) }

    // A profile's settings, every section: to `done(settings)`, null where it cannot be read.
    function profile(uuid: string, done: var): void {
        Yoke.link.ask(unit, "network.profile", JSON.stringify({ "uuid": uuid }), a => done(Yoke.json(a)?.settings ?? null), r => done(null))
    }

    function _command(type: string, payload: var): void {
        root.busy = true
        root.lastError = ""
        root.lastDone = ""
        Yoke.link.command(unit, type, JSON.stringify(payload), ack => {
            root.busy = false
            if (ack.outcome === "OUTCOME_FAILED")
                root.lastError = ack.line
            else
                root.lastDone = ack.line
            root.refresh()
        }, refusal => {
            root.busy = false
            root.lastError = refusal.message || refusal.code
        })
    }

    function _said(line: string, severity: int): void {
        root.activity = [{ "at": Date.now(), "line": line, "severity": severity }].concat(root.activity).slice(0, 50)
    }

    StreamJoin {
        id: devicesJoin

        unit: root.unit
        stream: "network.devices"
        wanted: root.wanted
        onValue: v => {
            root.devices = (v.devices ?? []).filter(d => d.kind !== "loopback")
            root.refresh()
        }
    }

    // What the manager says happened, as it happens: kept for the manager's Activity view.
    Connections {
        target: Yoke.link
        function onReceived(e: var): void {
            if (e.type !== "unit.occurrence.reported" || !e.occurrence || !e.occurrence.startsWith("network."))
                return
            root._said(e.line || e.occurrence, e.severity ?? 10)
            vpnLook.restart()
        }
    }

    Connections {
        target: Yoke
        function onAttachedChanged(): void {
            if (Yoke.attached && root.wanted)
                root.refresh()
            else if (Yoke.attached)
                root._askProfiles()
        }
    }

    // A VPN going up or down says itself as connected or disconnected: the profiles are asked again.
    Timer {
        id: vpnLook
        interval: 600
        onTriggered: if (Yoke.attached) root._askProfiles()
    }
}
