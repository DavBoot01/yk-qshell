pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell

// The weather at a place, as Open-Meteo forecasts it, from the unit weather of the shell's application:
// its stream weather.status joined to its question, its question weather.places, and its commands
// weather.settings.set and weather.refresh.
//
// ── Properties ────────────────────────────────────────────────────────────────
//   place       — {name, latitude, longitude, country, region}, null until one is chosen
//   current     — {temperature, feels_like, humidity, wind_speed, wind_direction, is_day, code, text, kind}
//   hourly      — the next 24 hours: [{at, temperature, precipitation_probability, is_day, text, kind}]
//   daily       — the next 7 days: [{at, max, min, precipitation_probability, sunrise, sunset, text, kind}]
//   unit        — "°C" or "°F"
//   updatedAt, reading, failure
//
// ── Functions ─────────────────────────────────────────────────────────────────
//   search(text, done)   — the places a name may mean: done([{name, country, region, latitude, longitude}])
//   choose(place), setFahrenheit(on), refresh()
//   glyph(kind, isDay)   — the glyph of a kind of weather
Singleton {
    id: root

    readonly property string unitName: "weather"
    readonly property bool ready: _status !== null
    readonly property string error: join.error
    property string lastError: ""

    function initialize(): void {}

    readonly property var place: _status ? (_status.place ?? null) : null
    readonly property var current: _status ? (_status.current ?? null) : null
    readonly property var hourly: _status ? (_status.hourly ?? []) : []
    readonly property var daily: _status ? (_status.daily ?? []) : []
    readonly property bool fahrenheit: _status ? !!_status.fahrenheit : false
    readonly property string unit: _status && _status.units && _status.units.temperature ? _status.units.temperature : (fahrenheit ? "°F" : "°C")
    readonly property string windUnit: _status && _status.units && _status.units.wind_speed ? _status.units.wind_speed : "km/h"
    readonly property real updatedAt: _status && _status.updated_at ? _status.updated_at : 0
    readonly property bool reading: _status ? !!_status.reading : false
    readonly property string failure: _status && _status.error ? _status.error : ""
    readonly property bool available: current !== null && current !== undefined && current.temperature !== undefined

    function degrees(v: var): string {
        return v === null || v === undefined ? "–" : Math.round(v) + "°"
    }

    function glyph(kind: string, isDay: bool): string {
        switch (kind) {
        case "clear": return isDay ? "󰖙" : "󰖔"
        case "cloudy": return isDay ? "󰖕" : "󰼱"
        case "overcast": return "󰖐"
        case "fog": return "󰖑"
        case "drizzle": return "󰖗"
        case "rain": return "󰖖"
        case "showers": return "󰼳"
        case "snow": return "󰼶"
        case "storm": return "󰙾"
        default: return "󰖐"
        }
    }

    function search(text: string, done: var): void {
        const language = (Qt.locale().name || "en").split("_")[0]
        Yoke.link.ask(root.unitName, "weather.places", JSON.stringify({ "query": text, "language": language }),
                      a => done(Yoke.json(a)?.places ?? []), r => done([]))
    }
    function choose(place: var): void {
        root._command("weather.settings.set", { "place": {
            "name": place.name, "latitude": place.latitude, "longitude": place.longitude,
            "country": place.country ?? null, "region": place.region ?? null } })
    }
    function setFahrenheit(on: bool): void { root._command("weather.settings.set", { "fahrenheit": on }) }
    function refresh(): void { root._command("weather.refresh", {}) }

    property var _status: null

    function _command(type: string, payload: var): void {
        root.lastError = ""
        Yoke.link.command(root.unitName, type, JSON.stringify(payload), ack => {
            if (ack.outcome === "OUTCOME_FAILED")
                root.lastError = ack.line
        }, refusal => root.lastError = refusal.message || refusal.code)
    }

    StreamJoin {
        id: join
        unit: root.unitName
        stream: "weather.status"
        onValue: v => root._status = v
    }
}
