pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Io

// WeatherIpc — the weather:  qs ipc call weather open [now|place]
IpcHandler {
    target: "weather"
    function open(view: string): void { WeatherMenu.open(WeatherMenu.focusedScreen(), view || "now") }
}
