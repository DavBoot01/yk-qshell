pragma Singleton

import QtQuick

import qs.services

// BluetoothGlyphs — what the Bluetooth page and manager draw for a device, from what bluetooth says it is:
// its kind, as Blueman tells devices apart (BlueZ's icon name, else the major class of the device), its
// services by the names a person knows, and the strength of its signal.
QtObject {
    // The kinds, by the icon name BlueZ gives a device; the glyph and the word a person reads.
    readonly property var _kinds: ({
        "audio-headset":     { "glyph": "󰋎", "label": "Headset" },
        "audio-headphones":  { "glyph": "󰋋", "label": "Headphones" },
        "audio-card":        { "glyph": "󰓃", "label": "Speaker" },
        "audio-speakers":    { "glyph": "󰓃", "label": "Speaker" },
        "camera-photo":      { "glyph": "󰄀", "label": "Camera" },
        "camera-video":      { "glyph": "󰕧", "label": "Video camera" },
        "computer":          { "glyph": "󰌢", "label": "Computer" },
        "input-gaming":      { "glyph": "󰊴", "label": "Game controller" },
        "input-keyboard":    { "glyph": "󰌌", "label": "Keyboard" },
        "input-mouse":       { "glyph": "󰍽", "label": "Mouse" },
        "input-tablet":      { "glyph": "󰓶", "label": "Tablet" },
        "modem":             { "glyph": "󰀂", "label": "Modem" },
        "multimedia-player": { "glyph": "󰎆", "label": "Media player" },
        "network-wireless":  { "glyph": "󰖩", "label": "Network" },
        "phone":             { "glyph": "󰏲", "label": "Phone" },
        "printer":           { "glyph": "󰐪", "label": "Printer" },
        "scanner":           { "glyph": "󰚫", "label": "Scanner" },
        "video-display":     { "glyph": "󰍹", "label": "Display" }
    })

    // The major class of device (bits 8–12) where BlueZ gives no icon.
    readonly property var _majors: ({
        1: { "glyph": "󰌢", "label": "Computer" },
        2: { "glyph": "󰏲", "label": "Phone" },
        3: { "glyph": "󰖩", "label": "Network" },
        4: { "glyph": "󰓃", "label": "Audio device" },
        5: { "glyph": "󰍽", "label": "Input device" },
        6: { "glyph": "󰐪", "label": "Imaging" },
        7: { "glyph": "󰖉", "label": "Wearable" },
        8: { "glyph": "󰊴", "label": "Toy" },
        9: { "glyph": "󰋑", "label": "Health" }
    })

    function _kind(d: var): var {
        const icon = d?.icon ?? ""
        if (_kinds[icon])
            return _kinds[icon]
        // A name BlueZ makes longer than the kind it is of: "phone-apple-iphone".
        for (const k in _kinds)
            if (icon.startsWith(k))
                return _kinds[k]
        return _majors[((d?.class ?? 0) >> 8) & 0x1f] ?? null
    }

    // A device's glyph.
    function device(d: var): string {
        return _kind(d)?.glyph ?? "󰂯"
    }

    // What a device is, for a person: "Headset", "Keyboard"; "" where nothing says.
    function kindName(d: var): string {
        const k = _kind(d)
        return k ? Translation.tr(k.label) : ""
    }

    // Whether a device is one of sound, whose profile — playback or headset — is the mixer's.
    function isAudio(d: var): bool {
        if ((d?.icon ?? "").startsWith("audio"))
            return true
        return (d?.services ?? []).some(s => ["a2dp-sink", "a2dp-source", "hsp-hs", "hfp-hf"].includes(s.name))
    }

    // The services a person connects one by one, as Blueman offers them, in the order it does; the rest a
    // device states (its battery, its identity, a vendor's own) are shown as details only.
    readonly property var connectable: [
        "a2dp-sink", "a2dp-source", "hfp-hf", "hsp-hs", "hid", "hog", "panu", "nap", "gn", "dun", "serial"
    ]

    readonly property var _services: ({
        "a2dp-sink":    { "glyph": "󰓃", "label": "Audio sink" },
        "a2dp-source":  { "glyph": "󰎆", "label": "Audio source" },
        "a2dp":         { "glyph": "󰎆", "label": "Audio" },
        "hfp-hf":       { "glyph": "󰋎", "label": "Handsfree" },
        "hfp-ag":       { "glyph": "󰏲", "label": "Handsfree gateway" },
        "hsp-hs":       { "glyph": "󰋎", "label": "Headset" },
        "hsp-ag":       { "glyph": "󰏲", "label": "Headset gateway" },
        "avrcp":        { "glyph": "󰐎", "label": "Remote control" },
        "avrcp-target": { "glyph": "󰐎", "label": "Remote control target" },
        "hid":          { "glyph": "󰌌", "label": "Input device" },
        "hog":          { "glyph": "󰌌", "label": "Input device (LE)" },
        "panu":         { "glyph": "󰖩", "label": "Network (PANU)" },
        "nap":          { "glyph": "󰖩", "label": "Network access point" },
        "gn":           { "glyph": "󰖩", "label": "Group network" },
        "dun":          { "glyph": "󰀂", "label": "Dial-up networking" },
        "serial":       { "glyph": "󰆍", "label": "Serial port" },
        "obex-push":    { "glyph": "󰈔", "label": "Object push" },
        "obex-ftp":     { "glyph": "󰉋", "label": "File transfer" },
        "pbap":         { "glyph": "󰈌", "label": "Phonebook" },
        "map":          { "glyph": "󰍡", "label": "Messages" },
        "battery":      { "glyph": "󰁹", "label": "Battery" },
        "pnp":          { "glyph": "󰋽", "label": "Device identity" },
        "device-info":  { "glyph": "󰋽", "label": "Device information" },
        "gap":          { "glyph": "󰂯", "label": "Generic access" },
        "gatt":         { "glyph": "󰂯", "label": "Generic attributes" }
    })

    function serviceGlyph(name: var): string {
        return _services[name ?? ""]?.glyph ?? "󰂯"
    }

    // A service for a person: its label where the Plugin names it, else its UUID cut short.
    function serviceName(s: var): string {
        const known = _services[s?.name ?? ""]
        if (known)
            return Translation.tr(known.label)
        const uuid = s?.uuid ?? ""
        return uuid.length > 8 ? uuid.substring(0, 8) + "…" : uuid
    }

    // The strength of a signal heard, 0 to 4 bars, from its RSSI in dBm; -1 where none is heard.
    function bars(rssi: var): int {
        if (rssi === null || rssi === undefined)
            return -1
        return rssi >= -55 ? 4 : rssi >= -67 ? 3 : rssi >= -78 ? 2 : rssi >= -89 ? 1 : 0
    }

    // A battery's glyph, by tens.
    function battery(pct: int): string {
        const glyphs = ["󰂎", "󰁺", "󰁻", "󰁼", "󰁽", "󰁾", "󰁿", "󰂀", "󰂁", "󰂂", "󰁹"]
        return glyphs[Math.max(0, Math.min(10, Math.round(pct / 10)))]
    }

    // The vendor and product from a modalias, as "046D:0327"; "" where there is none.
    function product(modalias: var): string {
        const m = /v([0-9A-Fa-f]{4})p([0-9A-Fa-f]{4})/.exec(modalias ?? "")
        return m ? (m[1] + ":" + m[2]).toUpperCase() : ""
    }

    // A size in bytes, as a person reads it: 512 B, 2.4 MB.
    function size(bytes: var): string {
        if (bytes === null || bytes === undefined)
            return ""
        const units = ["B", "kB", "MB", "GB", "TB"]
        let n = bytes, u = 0
        while (n >= 1000 && u < units.length - 1) { n /= 1000; u++ }
        return (u === 0 ? n : n.toFixed(n < 10 ? 1 : 0)) + " " + units[u]
    }
}
