pragma Singleton

import QtQuick
import Quickshell

import qs.services

// Format — how the managers write a size, a share, a span of time and a moment: one way everywhere.
Singleton {
    id: root

    // 1536 → "1.5 KiB"; the binary units, as the kernel and UDisks2 count.
    function bytes(n: real): string {
        if (n === undefined || n === null || isNaN(n))
            return "—"
        const units = ["B", "KiB", "MiB", "GiB", "TiB", "PiB"]
        let i = 0
        let v = Math.abs(n)
        while (v >= 1024 && i < units.length - 1) {
            v /= 1024
            i++
        }
        return (n < 0 ? "-" : "") + (i === 0 ? Math.round(v) : v.toFixed(v < 10 ? 1 : 0)) + " " + units[i]
    }

    // A drive's size as its maker states it, in powers of ten: 32017047552 → "32 GB".
    function capacity(n: real): string {
        const units = ["B", "kB", "MB", "GB", "TB", "PB"]
        let i = 0
        let v = n
        while (v >= 1000 && i < units.length - 1) {
            v /= 1000
            i++
        }
        return (i === 0 ? Math.round(v) : v.toFixed(v < 10 ? 1 : 0)) + " " + units[i]
    }

    function percent(p: real): string {
        return (p === undefined || p === null || isNaN(p)) ? "—" : (p < 10 ? p.toFixed(1) : Math.round(p)) + "%"
    }

    // 93784 seconds → "1d 2h", 3720 → "1h 2m", 75 → "1m 15s".
    function span(seconds: real): string {
        if (seconds === undefined || seconds === null || isNaN(seconds) || seconds < 0)
            return "—"
        const s = Math.floor(seconds)
        const d = Math.floor(s / 86400), h = Math.floor(s % 86400 / 3600), m = Math.floor(s % 3600 / 60)
        if (d > 0) return d + "d " + h + "h"
        if (h > 0) return h + "h " + m + "m"
        if (m > 0) return m + "m " + (s % 60) + "s"
        return s + "s"
    }

    // A moment, in milliseconds since the epoch, as long ago as it was: "now", "5 min ago", "yesterday 14:02".
    function ago(ms: real): string {
        if (!ms)
            return ""
        const d = new Date(ms)
        const seconds = (Date.now() - ms) / 1000
        if (seconds < 45) return Translation.tr("now")
        if (seconds < 3600) return Math.round(seconds / 60) + " " + Translation.tr("min ago")
        const today = new Date()
        if (d.toDateString() === today.toDateString())
            return Qt.formatTime(d, "hh:mm")
        return Qt.formatDateTime(d, "dd MMM hh:mm")
    }

    // A moment, in milliseconds since the epoch, with its seconds: "14:02:31", or "08 Dec 14:02:31".
    function clock(ms: real): string {
        if (!ms)
            return ""
        const d = new Date(ms)
        return d.toDateString() === new Date().toDateString() ? Qt.formatTime(d, "hh:mm:ss") : Qt.formatDateTime(d, "dd MMM hh:mm:ss")
    }
}
