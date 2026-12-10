pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io

import qs.services
import qs.modules.display
import qs.modules.updates
import qs.modules.weather
import qs.modules.printers
import qs.modules.processes
import qs.modules.clipboard
import qs.modules.network
import qs.modules.barconfig

// LauncherTools — what the launcher's field does beside the applications, by what it starts with:
//
//   = or a sum      the calculator: + − × ÷ % ^, brackets, sqrt sin cos tan log ln abs round, pi and e;
//                   Enter copies the result
//   :               emoji by name; Enter copies one
//   /               files under the home folder by name, from the Plugin files; Enter opens one
//   >               the shell's own actions — lock, suspend, a still of an area, the night light, do not
//                   disturb, the managers…; Enter runs one
//
// Every item is { glyph, title, line, run }: `run()` does it, after the launcher has closed.
Singleton {
    id: root

    // ── What the field holds ──────────────────────────────────────────────────
    // "calc", "emoji", "files", "actions", or "" for the applications.
    function mode(text: string): string {
        if (text.startsWith("="))
            return "calc"
        if (text.startsWith(":"))
            return "emoji"
        if (text.startsWith("/"))
            return "files"
        if (text.startsWith(">"))
            return "actions"
        // A sum typed as it is: digits and operators, and at least one operator between digits.
        if (/^[\d\s.,+\-*/%^()×÷]+$/.test(text) && /\d\s*[+\-*/%^×÷]\s*[\d(]/.test(text))
            return "calc"
        return ""
    }

    function hint(m: string): string {
        return ({
            "calc": Translation.tr("Enter copies the result"),
            "emoji": Translation.tr("Emoji by name: Enter copies one"),
            "files": Translation.tr("Files under your home by name: Enter opens one"),
            "actions": Translation.tr("The shell's actions: Enter runs one")
        })[m] ?? ""
    }

    // ── The calculator ────────────────────────────────────────────────────────
    // A small parser, never eval: a number, or NaN where the text is no sum.
    function calc(text: string): real {
        const src = text.replace(/^=/, "").replace(/×/g, "*").replace(/÷/g, "/").replace(/,/g, ".").trim()
        if (src === "")
            return NaN
        let i = 0
        const peek = () => { while (src[i] === " ") i++; return src[i] }
        const eat = c => { if (peek() === c) { i++; return true } return false }
        const fns = { "sqrt": Math.sqrt, "sin": Math.sin, "cos": Math.cos, "tan": Math.tan, "log": Math.log10,
                      "ln": Math.log, "abs": Math.abs, "round": Math.round, "floor": Math.floor, "ceil": Math.ceil }
        let expr, unary, power
        const atom = () => {
            if (eat("(")) {
                const v = expr()
                if (!eat(")")) throw "bracket"
                return v
            }
            peek()
            const m = /^(\d+(?:\.\d*)?|\.\d+)(?:e[+-]?\d+)?/i.exec(src.slice(i))
            if (m) { i += m[0].length; return parseFloat(m[0]) }
            const w = /^[a-z]+/i.exec(src.slice(i))
            if (w) {
                const name = w[0].toLowerCase()
                i += w[0].length
                if (name === "pi") return Math.PI
                if (name === "e") return Math.E
                if (fns[name]) return fns[name](unary())
            }
            throw "atom"
        }
        unary = () => eat("-") ? -unary() : eat("+") ? unary() : power()
        power = () => { const b = atom(); return eat("^") ? Math.pow(b, unary()) : b }
        const term = () => {
            let v = unary()
            for (;;) {
                if (eat("*")) v *= unary()
                else if (eat("/")) v /= unary()
                else if (eat("%")) v %= unary()
                else return v
            }
        }
        expr = () => {
            let v = term()
            for (;;) {
                if (eat("+")) v += term()
                else if (eat("-")) v -= term()
                else return v
            }
        }
        try {
            const v = expr()
            return peek() === undefined ? v : NaN
        } catch (e) {
            return NaN
        }
    }

    function _number(v: real): string {
        if (!isFinite(v))
            return String(v)
        const r = Math.round(v * 1e10) / 1e10
        return Math.abs(r) >= 1e15 || (r !== 0 && Math.abs(r) < 1e-6) ? r.toExponential(6) : String(r)
    }

    function calcItems(text: string): var {
        const v = calc(text)
        if (isNaN(v))
            return []
        const shown = _number(v)
        return [{ "glyph": "󰃬", "title": "= " + shown, "line": text.replace(/^=/, "").trim(),
                  "run": () => ClipboardService.copyText(shown) }]
    }

    // ── Emoji ─────────────────────────────────────────────────────────────────
    property var _emoji: []
    FileView {
        path: Qt.resolvedUrl("../../assets/emoji/emoji.json")
        onLoaded: {
            try { root._emoji = JSON.parse(text()) } catch (e) { root._emoji = [] }
        }
    }

    function emojiItems(text: string): var {
        const words = text.slice(1).trim().toLowerCase().split(/\s+/).filter(w => w)
        if (words.length === 0)
            return []
        const out = []
        for (const [ch, name] of root._emoji) {
            if (words.every(w => name.includes(w))) {
                out.push({ "glyph": ch, "title": name, "line": "", "emoji": true,
                           "run": () => ClipboardService.copyText(ch) })
                if (out.length >= 60)
                    break
            }
        }
        // Whole words first.
        return out.sort((a, b) => (b.title.split(" ").includes(words[0]) - a.title.split(" ").includes(words[0])))
    }

    // ── Files ─────────────────────────────────────────────────────────────────
    // Under the home folder, by name; to `done(items)`.
    function fileItems(text: string, done: var): void {
        const pattern = text.slice(1).trim()
        if (pattern.length < 2) {
            done([])
            return
        }
        const home = Quickshell.env("HOME")
        Files.search(home, pattern, v => {
            done((v.entries ?? []).slice(0, 40).map(e => ({
                "glyph": e.kind === "directory" ? "󰉋" : "󰈔",
                "title": e.name,
                "line": e.path.startsWith(home) ? "~" + e.path.slice(home.length) : e.path,
                "run": () => Quickshell.execDetached(["xdg-open", e.path])
            })))
        }, why => { console.warn("launcher: files.search: " + why); done([]) })
    }

    // ── The shell's actions ───────────────────────────────────────────────────
    readonly property var actions: [
        { "glyph": "󰌾", "title": "Lock", "line": "the screen", "run": () => LockService.lock() },
        { "glyph": "󰤄", "title": "Suspend", "line": "the computer sleeps", "run": () => SessionService.suspend() },
        { "glyph": "󰜉", "title": "Restart", "line": "the computer", "run": () => SessionService.reboot(false) },
        { "glyph": "󰐥", "title": "Power off", "line": "the computer", "run": () => SessionService.poweroff() },
        { "glyph": "󰍃", "title": "Log out", "line": "the session ends", "run": () => SessionService.logout() },
        { "glyph": "󰹑", "title": "Screenshot of an area", "line": "drawn with the mouse", "run": () => root._shot("area") },
        { "glyph": "󰍹", "title": "Screenshot of the screen", "line": "this screen", "run": () => root._shot("screen") },
        { "glyph": "󰑋", "title": "Record the screen", "line": "a click on the chip stops it", "run": () => root._record() },
        { "glyph": "󰖔", "title": "Night light", "line": "on or off", "run": () => DisplayService.toggleNight() },
        { "glyph": "󰂛", "title": "Do not disturb", "line": "on or off", "run": () => Notifications.setDnd(!Notifications.dnd) },
        { "glyph": "󰂛", "title": "Do not disturb for an hour", "line": "then on its own off", "run": () => Notifications.setDndFor(60) },
        { "glyph": "󰒲", "title": "Keep awake", "line": "on or off", "run": () => SessionService.setKeepAwake(!SessionService.keepAwake) },
        { "glyph": "󰦝", "title": "VPN", "line": "the first one up or down", "run": () => NetworkSettings.toggleVpnNamed("") },
        { "glyph": "󰌌", "title": "Next keyboard layout", "line": "", "run": () => KeyboardService.next() },
        { "glyph": "󰍹", "title": "Display settings", "line": "monitors, night light, idle, keyboard", "run": () => DisplayMenu.open(DisplayMenu.focusedScreen(), "monitors") },
        { "glyph": "󰖩", "title": "Network manager", "line": "devices, Wi-Fi, profiles, VPN", "run": () => NetworkMenu.open(NetworkMenu.focusedScreen(), "devices") },
        { "glyph": "󰚰", "title": "Updates", "line": "what waits to be installed", "run": () => UpdatesMenu.open(UpdatesMenu.focusedScreen(), "packages") },
        { "glyph": "󰖐", "title": "Weather", "line": "now and the next days", "run": () => WeatherMenu.open(WeatherMenu.focusedScreen(), "now") },
        { "glyph": "󰐪", "title": "Printers", "line": "and their jobs", "run": () => PrintersMenu.open(PrintersMenu.focusedScreen(), "printers") },
        { "glyph": "󰍛", "title": "Task manager", "line": "processes", "run": () => ProcessesMenu.open(ProcessesMenu.focusedScreen()) },
        { "glyph": "󰅌", "title": "Clipboard history", "line": "", "run": () => ClipboardMenu.open(ClipboardMenu.focusedScreen()) },
        { "glyph": "󰒓", "title": "Arrange the bar", "line": "which gadgets, where, and how", "run": () => BarSettings.open(BarSettings.focusedScreen()) }
    ]

    function actionItems(text: string): var {
        const words = text.slice(1).trim().toLowerCase().split(/\s+/).filter(w => w)
        return actions
            .map(a => Object.assign({}, a, { "title": Translation.tr(a.title), "line": a.line ? Translation.tr(a.line) : "" }))
            .filter(a => words.every(w => (a.title + " " + a.line).toLowerCase().includes(w)))
    }

    // ── Running, once the launcher has closed ─────────────────────────────────
    // What runs after the panel left the screen: a still must not catch it.
    property var _next: null
    function run(item: var): void {
        root._next = item.run
        PanelManager.close()
        later.restart()
    }
    Timer {
        id: later
        interval: 250
        onTriggered: {
            const f = root._next
            root._next = null
            if (f)
                f()
        }
    }

    function _shot(target: string): void {
        ScreenService.setOption("target", target)
        ScreenService.shot(DisplayMenu.focusedScreen()?.name ?? "")
    }
    function _record(): void {
        ScreenService.setOption("target", "screen")
        ScreenService.startRecording(DisplayMenu.focusedScreen()?.name ?? "")
    }
}
