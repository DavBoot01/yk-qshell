pragma ComponentBehavior: Bound

import QtQuick

import qs.themes
import qs.services
import qs.widgets
import qs.modules.storage
import qs.modules.health
import qs.modules.processes
import qs.modules.oci
import qs.modules.camera
import qs.modules.audio
import qs.modules.media
import qs.modules.screen
import qs.modules.updates
import qs.modules.printers

// Toasts — what the system says as it happens, at the top of the focused monitor, under the bar:
//
//   the power   plugged in, on battery, the battery full, low, critical; the profile changed
//               (the occurrences of the Plugin power)
//   the session the host woke (the Plugin session)
//   the load    the CPU saturated, the memory low, for long enough (the occurrences of the Plugin hw-monitor)
//   the microphone  an application began recording (AudioService.recordingApps)
//   the screen  a still or a recording of the screen saved, a click opens it; one that failed (the
//               occurrences of the Plugin screen)
//   the media   a player that begins a track (the occurrence media.track.changed of the Plugin media), and
//               the player after a media key (MediaService.announced); a click opens the bubble
//   updates     something to install, Arch's news, a reboot a new kernel wants (the Plugin updates)
//   printers    a printer that needs a hand, toner or ink low, a job printed (the Plugin printers)
//   a level     the screen's light changed from a key, as a bar (Brightness.announced)
//
// A toast leaves after `timeout`, and stays while the pointer is on it; the battery critical stays until
// the host is plugged in, or it is clicked. A level replaces the one before it. None shows under
// do-not-disturb but the battery low and critical, which a person must see.
//
// The stack, not its window: shell.qml puts it in a PopupStack, top centre.
Item {
    id: stack

    property int timeout: 4500

    // For its window (PopupStack): its size, and whether it shows.
    implicitWidth: 360
    implicitHeight: column.implicitHeight
    readonly property bool shown: toasts.count > 0

    // {key, glyph, title, line, level (0 info, 1 warn, 2 critical), sticky, value (-1 or 0–100), action}
    ListModel { id: toasts }

    function show(key: string, glyph: string, title: string, line: string, level: int, sticky: bool, value: int): void {
        stack.offer(key, glyph, title, line, level, sticky, "")
        if (value >= 0)
            for (let i = 0; i < toasts.count; i++)
                if (toasts.get(i).key === key)
                    toasts.setProperty(i, "value", value)
    }

    // A toast a click acts on: `action` names the manager it opens ("storage", "storage:space", …).
    function offer(key: string, glyph: string, title: string, line: string, level: int, sticky: bool, action: string): void {
        if (Notifications.dnd && level < 1)
            return
        const t = { "key": key, "glyph": glyph, "title": title, "line": line, "level": level, "sticky": sticky, "value": -1, "action": action, "born": Date.now() }
        for (let i = 0; i < toasts.count; i++) {
            if (toasts.get(i).key === key) {
                toasts.set(i, t)
                return
            }
        }
        toasts.insert(0, t)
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

    // What a click on a toast with an action opens.
    function _act(action: string): void {
        const [what, view] = action.split(":")
        const screen = StorageMenu.focusedScreen()
        switch (what) {
        case "storage": StorageMenu.open(screen, view || "drives"); break
        case "health": HealthMenu.open(screen, view || "services"); break
        case "processes": ProcessesMenu.open(screen, view || "cpu"); break
        case "containers": ContainersMenu.open(screen, view || "containers"); break
        case "updates": UpdatesMenu.open(screen, view || "packages"); break
        case "printers": PrintersMenu.open(screen, view || "printers"); break
        case "file": CameraService.openFile(action.slice(5)); break
        case "mixer": Mixer.open(screen, view || "playback"); break
        case "media": MediaBubble.openOn(screen?.name ?? ""); break
        }
    }

    function _occurred(e: var): void {
        if (e.type !== "unit.occurrence.reported" || !e.subject)
            return
        const d = e.detail ? Yoke.json(e.detail) : null
        const pct = d && d.percentage !== null && d.percentage !== undefined ? d.percentage + "%" : ""
        switch (e.occurrence) {
        case "power.supply.changed":
            stack.dismiss("battery-low")
            if (d && !d.on_battery)
                stack.dismiss("battery-critical")
            stack.show("supply", d && d.on_battery ? "󰂃" : "󰂄",
                     Translation.tr(d && d.on_battery ? "On battery" : "Plugged in"),
                     pct ? Translation.tr("The battery is at") + " " + pct : "", 0, false, -1)
            break
        case "power.battery.low":
            stack.show("battery-low", "󰂃", Translation.tr("Battery low"), e.line || pct, 1, false, -1)
            break
        case "power.battery.critical":
            stack.dismiss("battery-low")
            stack.show("battery-critical", "󰂎", Translation.tr("Battery critical"),
                     (e.line || pct) + " · " + Translation.tr("plug the computer in"), 2, true, -1)
            break
        case "power.battery.full":
            stack.show("battery-full", "󰁹", Translation.tr("Battery full"), Translation.tr("It can be unplugged"), 0, false, -1)
            break
        case "power.profile.changed":
            stack.show("profile", d && d.profile === "power-saver" ? "󰌪" : d && d.profile === "performance" ? "󰓅" : "󰾅",
                     Translation.tr("Power profile"), d ? d.profile : (e.line || ""), 0, false, -1)
            break
        case "storage.drive.added":
            if (d && (d.removable || (StorageService.drive(d.drive) && StorageService.isRemovable(StorageService.drive(d.drive)))))
                stack.offer("drive-" + d.drive, "󰕓", Translation.tr("Drive plugged in"),
                          [d.vendor, d.model].filter(s => s).join(" ") + (d.size ? " · " + Format.capacity(d.size) : "")
                          + " · " + Translation.tr("click to open"), 0, false, "storage")
            break
        case "storage.drive.removed":
            stack.dismiss("drive-" + (d ? d.drive : ""))
            if (d && d.mounted)
                stack.offer("drive-gone", "󰀦", Translation.tr("Drive removed while in use"),
                          [d.vendor, d.model].filter(s => s).join(" ") + " · " + Translation.tr("unmount or eject it before unplugging it"), 1, false, "")
            break
        case "storage.space.low":
            stack.offer("space-low", "󰋩", Translation.tr("Little space left"), e.line || "", 1, false, "storage:space")
            break
        case "storage.drive.failing":
            stack.offer("drive-failing", "󰀨", Translation.tr("A drive is failing"),
                      (e.line || "") + " · " + Translation.tr("copy what matters off it"), 2, true, "storage:health")
            break
        case "storage.job.finished":
            stack.offer("storage-job", d && d.failed ? "󰀨" : "󰄬", Translation.tr("Storage"), (d && d.line) || e.line || "", d && d.failed ? 1 : 0, false, "storage")
            break
        case "services.unit.failed":
            stack.offer("unit-failed-" + (d ? d.unit : ""), "󰀦", Translation.tr("A service failed"),
                      (d && d.unit ? d.unit : e.line || "") + " · " + Translation.tr("click to see it"), 1, false, "health:services")
            break
        case "logs.entry.critical":
            stack.offer("critical-" + (d ? d.cursor : ""), "󰀨", Translation.tr("A critical message in the journal"),
                      (d && d.unit ? d.unit + ": " : "") + ((d && d.line) || e.line || ""), 2, false, "health:logs")
            break
        case "hw.cpu.saturated":
            stack.offer("cpu-saturated", "󰻠", Translation.tr("The CPU is saturated"),
                      Translation.tr("CPU at %1 for a while").arg(SystemStats.cpuTotal + "%")
                      + " · " + Translation.tr("click to see it"), 1, false, "processes:cpu")
            break
        case "hw.memory.low":
            stack.offer("memory-low", "󰍛", Translation.tr("Memory is running low"),
                      Translation.tr("%1 available").arg(Format.bytes(SystemStats.ramAvailableMiB * 1048576))
                      + " · " + Translation.tr("click to see it"), 2, false, "processes:memory")
            break
        case "processes.cpu.hog":
        case "processes.memory.hog":
            stack.offer(e.occurrence, e.occurrence === "processes.cpu.hog" ? "󰻠" : "󰍛",
                      Translation.tr(e.occurrence === "processes.cpu.hog" ? "A process is using a lot of CPU" : "A process is using a lot of memory"),
                      (e.line || "") + " · " + Translation.tr("click to see it"), 1, false,
                      e.occurrence === "processes.cpu.hog" ? "processes:cpu" : "processes:memory")
            break
        case "containers.container.exited":
            if (e.severity >= 30)
                stack.offer("ctr-" + (d ? d.id : ""), "󰡨", Translation.tr("A container stopped with an error"), e.line || "", 1, false, "containers")
            break
        case "containers.container.unhealthy":
            stack.offer("ctr-" + (d ? d.id : ""), "󰡨", Translation.tr("A container is unhealthy"), e.line || "", 1, false, "containers")
            break
        case "containers.container.oom":
            stack.offer("ctr-" + (d ? d.id : ""), "󰀨", Translation.tr("A container ran out of memory"), e.line || "", 2, false, "containers")
            break
        case "screen.shot.saved":
            // A still drawn on is told once kept (ScreenService.edited).
            if (d && !ScreenService.edit)
                stack.offer("screen-saved", "󰹑", Translation.tr("Still saved"),
                          d.path.split("/").pop() + (d.copied ? " · " + Translation.tr("on the clipboard") : "") + " · " + Translation.tr("click to open"),
                          0, false, "file:" + d.path)
            break
        case "screen.recording.saved":
            if (d)
                stack.offer("screen-saved", "󰕧", Translation.tr("Recording saved"),
                          d.path.split("/").pop() + " · " + Translation.tr("click to open"), 0, false, "file:" + d.path)
            break
        case "screen.recording.failed":
            stack.offer("screen-failed", "󰀨", Translation.tr("The recording failed"), e.line || "", 1, false, "")
            break
        case "media.track.changed":
            // A player that begins a track: not while the bubble shows it already.
            if (!MediaBubble.opened && d)
                stack.offer("media", "󰝚", d.title || d.identity,
                          [(d.artists ?? []).join(", "), d.identity].filter(s => s).join(" · "), 0, false, "media")
            break
        case "updates.available":
            stack.offer("updates", "󰚰", Translation.tr("Updates available"),
                      (e.line || "") + " · " + Translation.tr("click to see them"), 0, false, "updates")
            break
        case "updates.news":
            stack.offer("updates-news-" + (d ? d.at : ""), "󰎕", Translation.tr("Arch Linux news"),
                      ((d && d.title) || e.line || "") + " · " + Translation.tr("read it before upgrading"), 1, false, "updates:news")
            break
        case "updates.reboot":
            stack.offer("updates-reboot", "󰜉", Translation.tr("Restart wanted"),
                      Translation.tr("A new kernel was installed: restart to use it"), 1, false, "updates")
            break
        case "printers.attention":
            stack.offer("printer-" + (d ? d.printer : ""), "󰐪", Translation.tr("A printer needs a hand"), e.line || "", 2, false, "printers")
            break
        case "printers.supply.low":
            stack.offer("printer-supply-" + (d ? d.printer : ""), "󰐪", Translation.tr("Toner or ink runs low"), e.line || "", 1, false, "printers")
            break
        case "printers.job.done":
            stack.offer("printer-job", "󰄬", Translation.tr("Printed"), e.line || "", 0, false, "printers:jobs")
            break
        case "session.woke":
            stack.show("woke", "󰖨", Translation.tr("Welcome back"), Translation.tr("The computer woke from sleep"), 0, false, -1)
            break
        }
    }

    Connections {
        target: Yoke.link
        function onReceived(event: var): void { stack._occurred(event) }
    }

    // An application that begins recording is told once, while it records; the ones recording when the
    // shell starts are not.
    property var _recorders: null
    Connections {
        target: AudioService
        function onRecordingAppsChanged(): void {
            const now = AudioService.recordingApps
            if (stack._recorders !== null)
                for (const app of now.filter(a => !stack._recorders.includes(a)))
                    stack.offer("mic-" + app, "󰍬", Translation.tr("The microphone is in use"),
                              app + " · " + Translation.tr("click to see it"), 0, false, "mixer:recording")
            stack._recorders = now
        }
    }

    // A still or a recording made: a click opens it. Not while the bubble shows it already.
    Connections {
        target: CameraService
        function onSaved(kind: string, path: string): void {
            if (kind === "photo" && CameraBubble.opened)
                return
            stack.offer("camera-saved", kind === "photo" ? "󰄀" : "󰕧", Translation.tr(kind === "photo" ? "Still saved" : "Recording saved"),
                      path.split("/").pop() + " · " + Translation.tr("click to open"), 0, false, "file:" + path)
        }
        function onFailed(kind: string, line: string): void {
            stack.offer("camera-failed", "󰀨", Translation.tr(kind === "photo" ? "The still was not taken" : "The recording failed"), line, 1, false, "")
        }
    }

    Connections {
        target: ScreenService
        function onShotTaken(path: string): void {
            if (ScreenService.edit)
                ScreenEditor.open(path)
        }
        function onEdited(path: string, changed: bool): void {
            stack.offer("screen-saved", "󰹑", Translation.tr("Still saved"),
                      path.split("/").pop() + (ScreenService.copy ? " · " + Translation.tr("on the clipboard") : "") + " · " + Translation.tr("click to open"),
                      0, false, "file:" + path)
        }
        function onFailed(line: string): void {
            stack.offer("screen-failed", "󰀨", Translation.tr("The screen was not taken"), line, 1, false, "")
        }
    }

    // A media key: the player as it is once it has taken the key.
    Connections {
        target: MediaService
        function onAnnounced(kind: string): void { mediaKey.restart() }
    }
    Timer {
        id: mediaKey
        interval: 350
        onTriggered: {
            const p = MediaService.player
            if (!p || MediaBubble.opened)
                return
            stack.offer("media", MediaService.playing ? "󰐊" : "󰏤", MediaService.title || p.identity,
                      [MediaService.artist, p.identity].filter(s => s).join(" · "), 0, false, "media")
        }
    }

    Connections {
        target: Brightness
        function onAnnounced(): void {
            stack.show("brightness", "󰃠", Translation.tr("Brightness"), "", 0, false, Brightness.percent)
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
                required property string action
                required property double born

                width: column.width
                height: content.implicitHeight + 20
                radius: Theme.rounding.card ?? 14
                color: Theme.glass.enabled ? "transparent" : Theme.launcher.background
                border.width: level > 0 ? 1 : 0
                border.color: level === 2 ? Theme.widget.colorCritical : Theme.widget.colorWarn

                // Glass where the theme is (Theme.glass), under the border of a level.
                GlassPanel {
                    anchors.fill: parent
                    z: -1
                    visible: Theme.glass.enabled
                    radius: card.radius
                }

                opacity: 0
                Component.onCompleted: opacity = 1
                Behavior on opacity { NumberAnimation { duration: Theme.animation.duration } }

                Timer {
                    interval: stack.timeout
                    running: !card.sticky && !hover.containsMouse
                    // A toast replaced in place starts its time again.
                    property double _born: card.born
                    on_BornChanged: restart()
                    onTriggered: stack.dismiss(card.key)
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
                    cursorShape: card.action !== "" ? Qt.PointingHandCursor : Qt.ArrowCursor
                    onClicked: {
                        if (card.action !== "")
                            stack._act(card.action)
                        stack.dismiss(card.key)
                    }
                }
            }
        }
    }
}
