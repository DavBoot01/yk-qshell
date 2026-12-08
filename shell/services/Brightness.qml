pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell

// The lights — the screen's backlight, the keyboard's — from the unit brightness of the shell's application:
// its stream brightness.status, joined to its question for the present, and its command brightness.set.
// Nothing here writes to /sys or speaks to logind.
//
// ── Properties ────────────────────────────────────────────────────────────────
//   available        — a screen whose light can be set
//   percent          — the screen's light, 0–100 (what was last asked while it is on its way)
//   hasKeyboard      — a keyboard with a light
//   keyboardPercent  — the keyboard's light, 0–100
//   lights           — every light: [{id, kind: "screen"|"keyboard", name, output, value, max, percent}]
//   lastError        — the last command's failure, "" once one succeeds
//
// ── Functions ─────────────────────────────────────────────────────────────────
//   set(percent)            — the screen to a share; never below 1 %, the Plugin's floor
//   step(steps)             — the screen by steps of `stepPercent`, positive up
//   setLight(id, percent)   — any light to a share
//   stepLight(id, steps)    — any light by steps
Singleton {
    id: root

    readonly property string unit: "brightness"
    readonly property int stepPercent: 5

    readonly property bool ready: _status !== null
    readonly property string error: join.error
    property string lastError: ""

    function initialize(): void {}

    // A change asked from a key: the shell shows the level for a moment.
    signal announced()

    readonly property var lights: _status ? (_status.lights ?? []) : []
    readonly property var screen: lights.find(l => _status && l.id === _status.screen) ?? null
    readonly property var keyboard: lights.find(l => _status && l.id === _status.keyboard) ?? null

    readonly property bool available: screen !== null
    readonly property int percent: screen ? percentOf(screen) : 0
    readonly property bool hasKeyboard: keyboard !== null
    readonly property int keyboardPercent: keyboard ? percentOf(keyboard) : 0

    // A light's share as it stands, or as last asked while that is on its way.
    function percentOf(light: var): int {
        const asked = root._asked[light.id];
        return Math.round(asked !== undefined ? asked : light.percent);
    }

    function set(percent: real): void {
        if (root.screen)
            root.setLight(root.screen.id, percent);
    }

    function step(steps: int): void {
        if (root.screen)
            root.stepLight(root.screen.id, steps);
    }

    function setLight(id: string, percent: real): void {
        const asked = Object.assign({}, root._asked);
        asked[id] = Math.max(0, Math.min(100, Math.round(percent)));
        root._asked = asked;
        if (root._sending[id] === undefined)
            root._send(id);
    }

    // A keyboard's light has a few levels: a step is one of them.
    function stepLight(id: string, steps: int): void {
        const light = root.lights.find(l => l.id === id);
        if (!light || steps === 0)
            return;
        if (light.kind === "keyboard" && light.max > 0 && light.max <= 10) {
            const level = Math.max(0, Math.min(light.max, Math.round(root.percentOf(light) * light.max / 100) + steps));
            root.setLight(id, level * 100 / light.max);
            return;
        }
        const now = root.percentOf(light);
        // Below 10 % the steps are of 1: the light's lowest levels are where a dark room needs them.
        const size = (steps < 0 ? now <= 10 : now < 10) ? 1 : root.stepPercent;
        root.setLight(id, Math.max(1, now + steps * size));
    }

    // ── Internals ─────────────────────────────────────────────────────────────
    property var _status: null
    // By light, the share last asked and not yet seen; and the one in flight.
    property var _asked: ({})
    property var _sending: ({})

    function _send(id: string): void {
        const sending = Object.assign({}, root._sending);
        sending[id] = root._asked[id];
        root._sending = sending;
        const payload = JSON.stringify({ "light": id, "percent": sending[id] });
        const settled = () => {
            const sent = root._sending[id];
            const next = Object.assign({}, root._sending);
            delete next[id];
            root._sending = next;
            const asked = root._asked[id];
            if (asked !== undefined && asked !== sent)
                root._send(id);
        };
        Yoke.link.command(unit, "brightness.set", payload, ack => {
            root.lastError = ack.outcome === "OUTCOME_FAILED" ? ack.line : "";
            settled();
        }, refusal => {
            root.lastError = refusal.message || refusal.code;
            settled();
        });
    }

    // What was asked of a light is now what is: what it reports speaks for it again.
    function _seen(lights: var): void {
        let asked = null;
        for (const l of lights) {
            if (root._asked[l.id] === undefined || root._sending[l.id] !== undefined)
                continue;
            if (Math.abs(l.percent - root._asked[l.id]) < 1) {
                asked = asked ?? Object.assign({}, root._asked);
                delete asked[l.id];
            }
        }
        if (asked)
            root._asked = asked;
    }

    // Should a light never come back to what was asked — a light of few levels, another program — what it
    // reports speaks again once nothing is in flight for it.
    Timer {
        interval: 600
        running: Object.keys(root._asked).some(id => root._sending[id] === undefined)
        onTriggered: {
            const asked = {};
            for (const id of Object.keys(root._asked))
                if (root._sending[id] !== undefined)
                    asked[id] = root._asked[id];
            root._asked = asked;
        }
    }

    StreamJoin {
        id: join

        unit: root.unit
        stream: "brightness.status"
        onValue: v => {
            root._status = v;
            root._seen(v.lights ?? []);
        }
    }
}
