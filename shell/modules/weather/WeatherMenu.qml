pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick

import qs.containers

// WeatherMenu — the weather at the place chosen, in CenterOverlay (contentId "weather"): from the clock page, the bar, or `qs ipc call weather open`.
CenterMenu {
    id: root

    contentId: "weather"
    content: Component { WeatherPanel {} }

    // "now" | "place"
    view: "now"
}
