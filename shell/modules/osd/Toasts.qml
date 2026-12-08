pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland

import qs.themes
import qs.services

// Toasts — what the system says as it happens, at the top of the focused monitor, under the bar:
//
//   the power   plugged in, on battery, the battery full, low, critical; the profile changed
//               (the occurrences of the Plugin power)
//   the session the host woke (the Plugin session)
//   a level     the screen's light changed from a key, as a bar (Brightness.announced)
//
// A toast leaves after `timeout`, and stays while the pointer is on it; the battery critical stays until
// the host is plugged in, or it is clicked. A level replaces the one before it. None shows under
// do-not-disturb but the battery low and critical, which a person must see.
PanelWindow {
    id: win

    property int timeout: 4500

    screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]

    WlrLayershell.namespace: "myshell:toasts"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    exclusiveZone: 0
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"

    anchors { top: true }
    margins { top: 58 }
    implicitWidth: 360
    implicitHeight: Math.max(1, column.implicitHeight)
    visible: toasts.count > 0

    // {key, glyph, title, line, level (0 info, 1 warn, 2 critical), sticky, value (-1 or 0–100)}
    ListModel { id: toasts }

    function show(key: string, glyph: string, title: string, line: string, level: int, sticky: bool, value: int): void {
        if (Notifications.dnd && level < 1)
            return
        for (let i = 0; i < toasts.count; i++) {
            if (toasts.get(i).key === key) {
                toasts.set(i, { "key": key, "glyph": glyph, "title": title, "line": line, "level": level, "sticky": sticky, "value": value, "born": Date.now() })
                return
            }
        }
        toasts.insert(0, { "key": key, "glyph": glyph, "title": title, "line": line, "level": level, "sticky": sticky, "value": value, "born": Date.now() })
        while (toasts.count > 4)
            toasts.remove(toasts.count - 1)
    }

    function dismiss(key: string): void {
        for (let i = 0; i < toasts.count; i++) {
            if (toasts.get(i).key === key) {
                toasts.remove(i)
                return
            }
        }
    }

    function _occurred(e: var): void {
        if (e.type !== "unit.occurrence.reported" || !e.subject)
            return
        const d = e.detail ? Yoke.json(e.detail) : null
        const pct = d && d.percentage !== null && d.percentage !== undefined ? d.percentage + "%" : ""
        switch (e.occurrence) {
        case "power.supply.changed":
            win.dismiss("battery-low")
            if (d && !d.on_battery)
                win.dismiss("battery-critical")
            win.show("supply", d && d.on_battery ? "󰂃" : "󰂄",
                     Translation.tr(d && d.on_battery ? "On battery" : "Plugged in"),
                     pct ? Translation.tr("The battery is at") + " " + pct : "", 0, false, -1)
            break
        case "power.battery.low":
            win.show("battery-low", "󰂃", Translation.tr("Battery low"), e.line || pct, 1, false, -1)
            break
        case "power.battery.critical":
            win.dismiss("battery-low")
            win.show("battery-critical", "󰂎", Translation.tr("Battery critical"),
                     (e.line || pct) + " · " + Translation.tr("plug the computer in"), 2, true, -1)
            break
        case "power.battery.full":
            win.show("battery-full", "󰁹", Translation.tr("Battery full"), Translation.tr("It can be unplugged"), 0, false, -1)
            break
        case "power.profile.changed":
            win.show("profile", d && d.profile === "power-saver" ? "󰌪" : d && d.profile === "performance" ? "󰓅" : "󰾅",
                     Translation.tr("Power profile"), d ? d.profile : (e.line || ""), 0, false, -1)
            break
        case "session.woke":
            win.show("woke", "󰖨", Translation.tr("Welcome back"), Translation.tr("The computer woke from sleep"), 0, false, -1)
            break
        }
    }

    Connections {
        target: Yoke.link
        function onReceived(event: var): void { win._occurred(event) }
    }

    Connections {
        target: Brightness
        function onAnnounced(): void {
            win.show("brightness", "󰃠", Translation.tr("Brightness"), "", 0, false, Brightness.percent)
        }
    }

    // A level follows what it shows while it is up.
    Connections {
        target: Brightness
        function onPercentChanged(): void {
            for (let i = 0; i < toasts.count; i++)
                if (toasts.get(i).key === "brightness")
                    toasts.setProperty(i, "value", Brightness.percent)
        }
    }

    Column {
        id: column
        width: parent.width
        spacing: 8

        Repeater {
            model: toasts
            delegate: Rectangle {
                id: card
                required property int index
                required property string key
                required property string glyph
                required property string title
                required property string line
                required property int level
                required property bool sticky
                required property int value
                required property double born

                width: column.width
                height: content.implicitHeight + 20
                radius: Theme.rounding.card ?? 14
                color: Theme.launcher.background
                border.width: level > 0 ? 1 : 0
                border.color: level === 2 ? Theme.widget.colorCritical : Theme.widget.colorWarn

                opacity: 0
                Component.onCompleted: opacity = 1
                Behavior on opacity { NumberAnimation { duration: Theme.animation.duration } }

                Timer {
                    interval: win.timeout
                    running: !card.sticky && !hover.containsMouse
                    // A toast replaced in place starts its time again.
                    property double _born: card.born
                    on_BornChanged: restart()
                    onTriggered: win.dismiss(card.key)
                }

                Row {
                    id: content
                    anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; leftMargin: 14; rightMargin: 14 }
                    spacing: 12

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: card.glyph
                        color: card.level === 2 ? Theme.widget.colorCritical : card.level === 1 ? Theme.widget.colorWarn : Theme.colors.primary
                        font.family: Theme.widget.fontFamily
                        font.pixelSize: 26
                    }
                    Column {
                        anchors.verticalCenter: parent.verticalCenter
                        width: content.width - 50
                        spacing: 4
                        Text {
                            width: parent.width
                            text: card.title + (card.value >= 0 ? "  " + card.value + "%" : "")
                            color: Theme.widget.textColor
                            font.family: Theme.widget.fontFamily
                            font.pixelSize: Theme.widget.fontSize
                            font.bold: true
                            elide: Text.ElideRight
                        }
                        Text {
                            visible: card.line !== ""
                            width: parent.width
                            text: card.line
                            color: Theme.widget.textColorDim
                            font.family: Theme.widget.fontFamily
                            font.pixelSize: Theme.widget.fontSizeSmall
                            wrapMode: Text.WordWrap
                        }
                        // A level, as a bar.
                        Rectangle {
                            visible: card.value >= 0
                            width: parent.width
                            height: 6
                            radius: 3
                            color: Theme.colors.outline
                            Rectangle {
                                width: Math.max(6, parent.width * card.value / 100)
                                height: parent.height
                                radius: 3
                                color: Theme.colors.primary
                                Behavior on width { NumberAnimation { duration: 80 } }
                            }
                        }
                    }
                }

                MouseArea {
                    id: hover
                    anchors.fill: parent
                    hoverEnabled: true
                    onClicked: win.dismiss(card.key)
                }
            }
        }
    }
}
