pragma Singleton

import QtQuick

import qs.services

// AudioGlyphs — what the audio page draws for a device, from what audio says it is.
QtObject {
    // An output's or an input's glyph: its form where audio states one (0.2.0), else what its bus and its
    // name tell.
    function device(d: var, input: bool): string {
        switch (d?.form ?? "") {
        case "headphones": return "󰋋"
        case "headset":    return "󰋎"
        case "hdmi":       return "󰡁"
        case "speaker":    return "󰓃"
        case "mic":        return "󰍬"
        case "webcam":     return "󰖠"
        }
        const name = (d?.description ?? "").toLowerCase()
        if (name.includes("hdmi") || name.includes("displayport")) return "󰡁"
        if (name.includes("webcam")) return "󰖠"
        if (d?.bus === "bluetooth") return input ? "󰋎" : "󰋋"
        if (d?.bus === "usb") return input ? "󰍬" : "󰓃"
        return input ? "󰍬" : "󰓃"
    }

    function card(c: var): string {
        const name = (c?.description ?? "").toLowerCase()
        if (name.includes("hdmi") || name.includes("displayport")) return "󰡁"
        if (name.includes("webcam")) return "󰖠"
        if (c?.bus === "bluetooth") return "󰋋"
        if (c?.bus === "usb") return "󰕓"
        return "󰓃"
    }

    function busName(bus: var): string {
        switch (bus ?? "") {
        case "bluetooth": return "Bluetooth"
        case "usb":       return "USB"
        case "pci":       return Translation.tr("Built-in")
        default:          return bus ?? ""
        }
    }
}
