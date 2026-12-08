pragma Singleton

import QtQuick
import Quickshell

// Glyphs — what the network manager shows for a kind of device or profile, and for a state.
Singleton {
    function kind(k: string): string {
        return ({
            "wifi": "󰖩", "ethernet": "󰈀", "bluetooth": "󰂯", "modem": "󰄜", "bridge": "󱂇", "bond": "󰌘",
            "vlan": "󰛳", "tun": "󰒄", "wireguard": "󰦝", "vpn": "󰦝", "veth": "󰡨", "wifi-p2p": "󰖩",
            "loopback": "󰑙"
        })[k] ?? "󰛳"
    }

    function kindName(k: string): string {
        return ({
            "wifi": "Wi-Fi", "ethernet": "Ethernet", "bluetooth": "Bluetooth", "modem": "Mobile broadband",
            "bridge": "Bridge", "bond": "Bond", "vlan": "VLAN", "tun": "Tunnel", "wireguard": "WireGuard",
            "vpn": "VPN", "veth": "Virtual Ethernet", "wifi-p2p": "Wi-Fi Direct", "loopback": "Loopback"
        })[k] ?? "Other"
    }

    function stateName(s: string): string {
        return ({
            "activated": "Connected", "disconnected": "Disconnected", "unavailable": "Unavailable",
            "unmanaged": "Not managed", "prepare": "Preparing", "config": "Configuring",
            "need_auth": "Needs authentication", "ip_config": "Getting an address", "ip_check": "Checking",
            "secondaries": "Waiting", "deactivating": "Disconnecting", "failed": "Failed"
        })[s] ?? s
    }

    // 0 idle, 1 working, 2 up, 3 failed
    function stateLevel(s: string): int {
        if (s === "activated") return 2
        if (s === "failed") return 3
        if (["prepare", "config", "need_auth", "ip_config", "ip_check", "secondaries", "deactivating"].includes(s)) return 1
        return 0
    }
}
