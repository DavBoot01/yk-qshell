pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell

// The session's media players — what MPRIS has on the session bus — from the unit media of the shell's
// application: its stream media.status, joined to its question for the present, and its commands
// media.control, media.seek and media.volume.set. Nothing here speaks to D-Bus.
//
// ── Properties ────────────────────────────────────────────────────────────────
//   players     — every player: [{id, identity, status, title, artists, album, art_url, length_us,
//                 position_us, position_at, rate, volume, can_*}]
//   player      — the one a person means: the Plugin's `active`, unless another was chosen here
//   playing     — the player plays
//   title, artist, art — the player's track, as shown
//   position    — where the player is, in seconds, moved on by the clock while it plays (read `tick`)
//   length      — the track's length in seconds, 0 when unknown
//
// ── Functions ─────────────────────────────────────────────────────────────────
//   playPause(), next(), previous(), stop()   — the player, or one named by id
//   seekTo(seconds), seekBy(seconds)
//   setVolume(0–1)
//   choose(id)  — the player the rest acts on, until it goes
//
// `announced(kind)` is emitted when a key asked something (kind: "play-pause", "next", "previous"): the
// shell shows the player for a moment.
Singleton {
    id: root

    readonly property string unit: "media"
    readonly property bool ready: _status !== null
    readonly property string error: join.error
    property string lastError: ""

    function initialize(): void {}

    signal announced(string kind)

    readonly property var players: _status ? (_status.players ?? []) : []
    property string chosen: ""
    readonly property var player: players.find(p => p.id === root.chosen)
                               ?? players.find(p => _status && p.id === _status.active)
                               ?? null
    readonly property bool available: player !== null
    readonly property bool playing: player !== null && player.status === "Playing"
    readonly property string title: player ? (player.title ?? "") : ""
    readonly property string artist: player ? (player.artists ?? []).join(", ") : ""
    readonly property string art: player && player.art_url ? player.art_url : ""
    readonly property real length: player && player.length_us ? player.length_us / 1e6 : 0

    // The clock that moves the position on while a player plays.
    property real tick: Date.now()
    Timer {
        interval: 500
        repeat: true
        running: root.playing
        onTriggered: root.tick = Date.now()
    }
    readonly property real position: {
        const p = root.player
        if (!p || p.position_us === null || p.position_us === undefined)
            return 0
        let s = p.position_us / 1e6
        if (p.status === "Playing")
            s += Math.max(0, root.tick - p.position_at) / 1000 * (p.rate || 1)
        return root.length > 0 ? Math.min(s, root.length) : s
    }

    function choose(id: string): void { root.chosen = id }

    function playPause(id: string): void { root._control(id, "play-pause") }
    function next(id: string): void { root._control(id, "next") }
    function previous(id: string): void { root._control(id, "previous") }
    function stop(id: string): void { root._control(id, "stop") }

    function seekTo(seconds: real): void {
        if (root.player)
            root._command("media.seek", { "player": root.player.id, "position_us": Math.round(Math.max(0, seconds) * 1e6) })
    }
    function seekBy(seconds: real): void {
        if (root.player)
            root._command("media.seek", { "player": root.player.id, "offset_us": Math.round(seconds * 1e6) })
    }
    function setVolume(v: real): void {
        if (root.player)
            root._command("media.volume.set", { "player": root.player.id, "volume": Math.max(0, Math.min(1, v)) })
    }

    // ── Internals ─────────────────────────────────────────────────────────────
    property var _status: null

    // A player chosen that goes away leaves the choice to the Plugin again.
    onPlayersChanged: if (root.chosen && !root.players.some(p => p.id === root.chosen)) root.chosen = ""

    function _control(id: string, action: string): void {
        const p = id ? root.players.find(x => x.id === id) : root.player
        if (!p)
            return
        root._command("media.control", { "player": p.id, "action": action })
    }

    function _command(type: string, payload: var): void {
        Yoke.link.command(root.unit, type, JSON.stringify(payload), ack => {
            root.lastError = ack.outcome === "OUTCOME_FAILED" ? ack.line : ""
        }, refusal => {
            root.lastError = refusal.message || refusal.code
        })
    }

    StreamJoin {
        id: join
        unit: root.unit
        stream: "media.status"
        onValue: v => root._status = v
    }
}
