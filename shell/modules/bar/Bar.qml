pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland

import qs
import qs.themes
import qs.widgets
import qs.services
import qs.modules.desktops
import qs.containers
import qs.modules.center
import qs.modules.launcher
import qs.modules.rightpanel
import qs.modules.session
import qs.modules.clipboard
import qs.modules.storage
import qs.modules.health
import qs.modules.containers
import qs.modules.updates
import qs.modules.printers
import qs.modules.weather
import qs.modules.display
import qs.modules.camera
import qs.modules.media
import qs.modules.screen
import qs.functions

// Bar — three floating pill islands, content only.
// Window infrastructure (PanelWindows, pill chrome, per-screen Variants)
// is handled by BarContainer in containers/.
//
// ── The gadgets ───────────────────────────────────────────────────────────────
// Every gadget is a Component below, and `catalog` says when each has something to show and something to
// say. Which zone each goes in, in what order and how (auto, always, in the "…" bubble, off) is BarConfig's,
// kept in ~/.config/yk-qshell/bar.json and changed in the bar's settings (BarSettings); each zone (BarZone)
// lays its gadgets out, and where its monitor leaves too little room, puts those of lowest priority behind
// a "…" (BarOverflow).
//
// ── Carousel panel ────────────────────────────────────────────────────────────
// All center-pill chips that open the CenterDropdown share a SINGLE Component
// instance (_carouselContent).  This is critical: Loader.sourceComponent
// compares object references — reusing the same instance means the carousel
// survives page switches without being destroyed and recreated.
//
// With pragma ComponentBehavior: Bound, Component{} blocks defined here can
// reference the `bar` id, so `bar._carouselContent` is accessible from every
// content Component child.
//
// ── IPC ───────────────────────────────────────────────────────────────────────
// Panels can be toggled from the compositor (opens on the focused screen):
//   qs ipc call panels toggle <clock|system|sensors|network|audio|wifi|bluetooth|power>
//   qs ipc call panels close
// The launcher, in the middle of the screen (Hyprland: bind = SUPER, SPACE, exec, …):
//   qs ipc call launcher toggle     the favourites, typing goes on in every application
//   qs ipc call launcher all        every application at once
BarContainer {
    id: bar
    position: "top"
    onStripRightClicked: screen => BarSettings.toggle(screen)

    // Shared carousel Component — one instance, referenced by all panel chips.
    property Component _carouselContent: Component { CenterCarousel {} }

    // The centre panel's pages, as the centre tab shows them while it is open.
    centerTabs: [
        { id: "system",  icon: "󰻠", label: "System"  },
        { id: "sensors", icon: "󰔏", label: "Sensors" },
        { id: "network", icon: "󰛳", label: "Network" }
    ]

    // Shared right-panel Component — the audio, Wi-Fi, Bluetooth and clock chips open it.
    property Component _rightPanelContent: Component { RightPanel {} }

    // The launcher (modules/launcher): the favourites first, every application
    // once something is typed; on the monitor Hyprland has focused.
    IpcHandler {
        target: "launcher"

        function toggle(): void { Launcher.toggle(Launcher.focusedScreen()) }
        function open(): void { Launcher.showFavorites(Launcher.focusedScreen()) }
        function all(): void { Launcher.toggleAll(Launcher.focusedScreen()) }
        // Every application, the field holding `text`: "=" the calculator, ":" emoji, "/" files, ">" actions
        function query(text: string): void { Launcher.showAll(text, Launcher.focusedScreen()) }
        function close(): void { PanelManager.close() }
    }

    IpcHandler {
        target: "panels"

        function toggle(name: string): void {
            // On the monitor Hyprland has focused, as every other panel opened from a key.
            const screen = Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name)
                ?? (Quickshell.screens.length > 0 ? Quickshell.screens[0] : null)
            switch (name) {
            case "system":
            case "sensors":
            case "network":
                PanelManager.toggle("center-dropdown", name, bar._carouselContent, screen)
                break
            case "audio":
            case "wifi":
            case "bluetooth":
            case "clock":
            case "power":
                PanelManager.toggle("side-right", name, bar._rightPanelContent, screen)
                break
            default:
                console.warn("[Bar] Unknown panel:", name)
            }
        }

        function close(): void { PanelManager.close() }
    }

    // ── The gadgets ───────────────────────────────────────────────────────────
    // Each one a Component, drawn where BarConfig puts it (BarZone) and in the "…" bubble (BarOverflow).

    // Launcher — the favourites in the middle of the screen, every
    // application once something is typed; a click again closes it
    property Component _launcher: Component {
        BarChip {
            id: launcherChip
            content: Component {
                LauncherButton {
                    iconSource:  AssetUtils.pathDistroLogo(SystemInfo.distroId)
                    onActivated: Launcher.toggle(launcherChip._resolvedScreen)
                }
            }
        }
    }

    // Virtual desktops (hyprland-vdm) — hidden when the service is unavailable
    property Component _desktops: Component {
        BarChip {
            content: Component {
                DesktopIndicator {
                    onOptionsRequested: (desktop, anchor) => DesktopOptions.open(anchor, desktop)
                }
            }
        }
    }

    // Scratchpads of the current desktop (hyprland-vdm 0.10) — hidden when none is declared
    property Component _scratchpads: Component {
        BarChip {
            content: Component {
                ScratchpadIndicator {}
            }
        }
    }

    // Storage — always there: a disk, and how many removable drives are plugged in; a click opens the
    // disks manager, a right click the drives in a bubble, each unmounted with one click
    property Component _storage: Component {
        BarChip {
            id: storageChip
            panelId:         "center-overlay"
            panelContentId:  "storage"
            panelContent:    StorageMenu.content
            takesRightClick: true
            onRightClicked:  StorageBubble.open(storageChip)
            Component.onCompleted:   StorageBubble.register(storageChip)
            Component.onDestruction: StorageBubble.unregister(storageChip)
            content: Component {
                Row {
                    spacing: 4
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "󰋊"
                        color: StorageService.drives.some(d => d.failing) ? Theme.widget.colorCritical : Theme.widget.textColor
                        font.family:    Theme.widget.fontFamily
                        font.pixelSize: Theme.widget.fontSize
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: StorageService.removable.length > 0
                        text: StorageService.removable.length
                        color: Theme.colors.primary
                        font.family:    Theme.widget.fontFamily
                        font.pixelSize: Theme.widget.fontSizeSmall
                    }
                }
            }
        }
    }

    // Media — the player at hand: whether it plays, and its track; a click, the bubble with its
    // picture, its place in the track and its controls; a middle click plays or pauses
    property Component _media: Component {
        BarChip {
            id: mediaChip
            takesClick:  true
            onClicked:   MediaBubble.open(mediaChip)
            Component.onCompleted:   MediaBubble.register(mediaChip)
            Component.onDestruction: MediaBubble.unregister(mediaChip)
            content: Component {
                Row {
                    spacing: 5
                    TapHandler {
                        acceptedButtons: Qt.MiddleButton
                        onTapped: MediaService.playPause("")
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: MediaService.playing ? "󰐊" : "󰏤"
                        color: MediaService.playing ? Theme.colors.primary : Theme.widget.textColorDim
                        font.family:    Theme.widget.fontFamily
                        font.pixelSize: Theme.widget.fontSize
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        width: Math.min(implicitWidth, 180)
                        text: MediaService.title !== "" ? MediaService.title
                            : MediaService.player ? MediaService.player.identity : ""
                        color: MediaService.playing ? Theme.widget.textColor : Theme.widget.textColorDim
                        elide: Text.ElideRight
                        font.family:    Theme.widget.fontFamily
                        font.pixelSize: Theme.widget.fontSizeSmall
                    }
                }
            }
        }
    }

    // Camera — the cameras in the middle of the screen: the picture, which camera and how, its
    // controls; a right click, the bubble: a still, a recording. Lit while the camera is on; red,
    // with its time, while a recording is made; the countdown before one
    property Component _camera: Component {
        BarChip {
            id: cameraChip
            panelId:        "center-overlay"
            panelContentId: "camera"
            panelContent:   CameraMenu.content
            takesRightClick: true
            onRightClicked:  CameraBubble.open(cameraChip)
            Component.onCompleted:   CameraBubble.register(cameraChip)
            Component.onDestruction: CameraBubble.unregister(cameraChip)
            content: Component {
                Row {
                    spacing: 4
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: CameraService.recordingNow ? "󰑊" : "󰄀"
                        color: CameraService.recordingNow ? Theme.widget.colorCritical
                             : CameraService.live ? Theme.colors.primary : Theme.widget.textColor
                        font.family:    Theme.widget.fontFamily
                        font.pixelSize: Theme.widget.fontSize
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: CameraService.recordingNow || CameraService.countdown > 0
                        text: CameraService.countdown > 0 ? CameraService.countdown
                            : CameraBubble.clock(CameraService.recordSeconds)
                        color: CameraService.countdown > 0 ? Theme.colors.primary : Theme.widget.colorCritical
                        font.family:    Theme.widget.fontFamily
                        font.pixelSize: Theme.widget.fontSizeSmall
                        font.bold: true
                    }
                }
            }
        }
    }

    // Screen — a click, the bubble: a still, a recording; a right click, a still of an area at once.
    // Red, with its time, while a recording is made, and a click stops it; the countdown before one
    property Component _screen: Component {
        BarChip {
            id: screenChip
            takesClick:  true
            takesRightClick: true
            onClicked: {
                if (ScreenService.recordingNow || ScreenService.countdown > 0)
                    ScreenService.stopRecording()
                else
                    ScreenBubble.open(screenChip)
            }
            onRightClicked: {
                ScreenService.setOption("target", "area")
                ScreenService.shot("")
            }
            Component.onCompleted:   ScreenBubble.register(screenChip)
            Component.onDestruction: ScreenBubble.unregister(screenChip)
            content: Component {
                Row {
                    spacing: 4
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: ScreenService.recordingNow ? "󰑊" : "󰹑"
                        color: ScreenService.recordingNow ? Theme.widget.colorCritical : Theme.widget.textColor
                        font.family:    Theme.widget.fontFamily
                        font.pixelSize: Theme.widget.fontSize
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: ScreenService.recordingNow || ScreenService.countdown > 0
                        text: ScreenService.countdown > 0 ? ScreenService.countdown
                            : ScreenBubble.clock(ScreenService.recordSeconds)
                        color: ScreenService.countdown > 0 ? Theme.colors.primary : Theme.widget.colorCritical
                        font.family:    Theme.widget.fontFamily
                        font.pixelSize: Theme.widget.fontSizeSmall
                        font.bold: true
                    }
                }
            }
        }
    }

    // Clipboard — the history in the middle of the screen; struck through while paused
    property Component _clipboard: Component {
        BarChip {
            panelId:        "center-overlay"
            panelContentId: "clipboard"
            panelContent:   ClipboardMenu.content
            content: Component {
                ClipboardWidget {
                    available: ClipboardService.available
                    paused:    ClipboardService.paused
                }
            }
        }
    }

    // CPU — opens carousel at "system" page
    property Component _cpu: Component {
        BarChip {
            panelId:        "center-dropdown"
            panelContentId: "system"
            panelContent:   bar._carouselContent
            content: Component {
                CpuWidget {
                    opacity: SystemStats.stale ? 0.4 : 1
                    totalPercent: SystemStats.cpuTotal
                    corePercents: SystemStats.cpuCores
                }
            }
        }
    }

    // RAM — also opens "system" page (both CPU and RAM chips highlight together)
    property Component _ram: Component {
        BarChip {
            panelId:        "center-dropdown"
            panelContentId: "system"
            panelContent:   bar._carouselContent
            content: Component {
                RamWidget {
                    opacity: SystemStats.stale ? 0.4 : 1
                    usedPercent: SystemStats.ramUsedPercent
                    usedMiB:     SystemStats.ramUsedMiB
                    totalMiB:    SystemStats.ramTotalMiB
                }
            }
        }
    }

    // Sensors — the CPU's temperature and every other one; opens carousel at "sensors" page
    property Component _sensors: Component {
        BarChip {
            panelId:        "center-dropdown"
            panelContentId: "sensors"
            panelContent:   bar._carouselContent
            content: Component {
                SensorsWidget {
                    celsius:      Sensors.cpuCelsius
                    level:        Sensors.level
                    temperatures: Sensors.temperatures
                }
            }
        }
    }

    // Network — opens carousel at "network" page
    property Component _network: Component {
        BarChip {
            panelId:        "center-dropdown"
            panelContentId: "network"
            panelContent:   bar._carouselContent
            content: Component {
                NetworkWidget {
                    connected:     Network.connected
                    type:          Network.type
                    ssid:          Network.ssid
                    wifiSignal:    Network.wifiSignal
                    rxBytesPerSec: Network.rxBytesPerSec
                    txBytesPerSec: Network.txBytesPerSec
                }
            }
        }
    }

    // Audio chip — toggles the right panel on the audio tab
    property Component _audio: Component {
        BarChip {
            panelId:        "side-right"
            panelContentId: "audio"
            panelContent:   bar._rightPanelContent
            content: Component {
                AudioWidget {
                    volume:     AudioService.volume
                    muted:      AudioService.muted
                    outputForm: AudioService.outputForm
                    hasInput:   AudioService.hasInput
                    inputMuted: AudioService.inputMuted
                    recording:  AudioService.recordingApps.length > 0
                    level:      AudioService.outputLevel
                    onStepped:  steps => AudioService.stepVolume(steps)
                    onMuteToggled: AudioService.toggleMute()
                }
            }
        }
    }

    // WiFi chip — toggles the right panel on the wifi tab
    property Component _wifi: Component {
        BarChip {
            panelId:        "side-right"
            panelContentId: "wifi"
            panelContent:   bar._rightPanelContent
            content: Component {
                Row {
                    spacing: 4
                    WiFiWidget {
                        anchors.verticalCenter: parent.verticalCenter
                        connected:  Network.connected
                        type:       Network.type
                        wifiSignal: Network.wifiSignal
                    }
                    // A VPN is up.
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: NetworkSettings.vpnActive !== null
                        text: "󰦝"
                        color: Theme.colors.primary
                        font.family:    Theme.widget.fontFamily
                        font.pixelSize: Theme.widget.fontSizeSmall
                    }
                }
            }
        }
    }

    // Bluetooth chip — toggles the right panel on the bluetooth tab
    property Component _bluetooth: Component {
        BarChip {
            panelId:        "side-right"
            panelContentId: "bluetooth"
            panelContent:   bar._rightPanelContent
            content: Component {
                BluetoothWidget {
                    available: BluetoothService.available
                    powered:   BluetoothService.powered
                    connected: BluetoothService.connected.length
                    asking:    BluetoothService.pairing !== null || BluetoothService.offers.length > 0
                    progress:  BluetoothService.progress
                }
            }
        }
    }

    // A failed unit — shown while one has failed: a warning and how many; a click opens the services
    property Component _health: Component {
        BarChip {
            panelId:        "center-overlay"
            panelContentId: "health"
            panelContent:   HealthMenu.content
            content: Component {
                Row {
                    spacing: 4
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "󰀦"
                        color: Theme.widget.colorWarn
                        font.family:    Theme.widget.fontFamily
                        font.pixelSize: Theme.widget.fontSize
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: HealthService.failed.length
                        color: Theme.widget.colorWarn
                        font.family:    Theme.widget.fontFamily
                        font.pixelSize: Theme.widget.fontSizeSmall
                    }
                }
            }
        }
    }

    // Containers — shown while one runs: the glyph and how many; a click opens them
    property Component _containers: Component {
        BarChip {
            panelId:        "center-overlay"
            panelContentId: "containers"
            panelContent:   ContainersMenu.content
            content: Component {
                Row {
                    spacing: 4
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "󰡨"
                        color: Theme.widget.textColor
                        font.family:    Theme.widget.fontFamily
                        font.pixelSize: Theme.widget.fontSize
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: ContainersService.running
                        color: Theme.widget.textColorDim
                        font.family:    Theme.widget.fontFamily
                        font.pixelSize: Theme.widget.fontSizeSmall
                    }
                }
            }
        }
    }

    // Updates — shown while something waits, or a new kernel wants a reboot; a click opens them
    property Component _updates: Component {
        BarChip {
            panelId:        "center-overlay"
            panelContentId: "updates"
            panelContent:   UpdatesMenu.content
            content: Component {
                Row {
                    spacing: 4
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: UpdatesService.reboot ? "󰜉" : "󰚰"
                        color: UpdatesService.reboot ? Theme.widget.colorWarn : Theme.widget.textColor
                        font.family:    Theme.widget.fontFamily
                        font.pixelSize: Theme.widget.fontSize
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: UpdatesService.count > 0
                        text: UpdatesService.count
                        color: Theme.widget.textColorDim
                        font.family:    Theme.widget.fontFamily
                        font.pixelSize: Theme.widget.fontSizeSmall
                    }
                }
            }
        }
    }

    // Printers — shown while a job is in the queue or a printer needs a hand; a click opens them
    property Component _printers: Component {
        BarChip {
            panelId:        "center-overlay"
            panelContentId: "printers"
            panelContent:   PrintersMenu.content
            content: Component {
                Row {
                    spacing: 4
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "󰐪"
                        color: PrintersService.troubled > 0 ? Theme.widget.colorCritical : Theme.widget.textColor
                        font.family:    Theme.widget.fontFamily
                        font.pixelSize: Theme.widget.fontSize
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: PrintersService.jobs.length > 0
                        text: PrintersService.jobs.length
                        color: Theme.widget.textColorDim
                        font.family:    Theme.widget.fontFamily
                        font.pixelSize: Theme.widget.fontSizeSmall
                    }
                }
            }
        }
    }

    // Keyboard — the layout in use, where there are more than one: a click goes to the next, the
    // wheel back and forth
    property Component _keyboard: Component {
        BarChip {
            content: Component {
                Text {
                    text: "󰌌 " + KeyboardService.short
                    color: Theme.widget.textColor
                    font.family:    Theme.widget.fontFamily
                    font.pixelSize: Theme.widget.fontSizeSmall
                    font.bold: true
                    MouseArea {
                        anchors.fill: parent
                        anchors.margins: -8
                        cursorShape: Qt.PointingHandCursor
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        onClicked: mouse => mouse.button === Qt.RightButton
                            ? DisplayMenu.open(DisplayMenu.focusedScreen(), "keyboard") : KeyboardService.next()
                        onWheel: wheel => wheel.angleDelta.y > 0 ? KeyboardService.previous() : KeyboardService.next()
                    }
                }
            }
        }
    }

    // Weather — now, a glyph and how warm; a click opens it
    property Component _weather: Component {
        BarChip {
            panelId:        "center-overlay"
            panelContentId: "weather"
            panelContent:   WeatherMenu.content
            content: Component {
                Row {
                    spacing: 4
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: WeatherService.available ? WeatherService.glyph(WeatherService.current.kind, WeatherService.current.is_day) : ""
                        color: Theme.widget.textColor
                        font.family:    Theme.widget.fontFamily
                        font.pixelSize: Theme.widget.fontSize
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: WeatherService.available ? WeatherService.degrees(WeatherService.current.temperature) : ""
                        color: Theme.widget.textColorDim
                        font.family:    Theme.widget.fontFamily
                        font.pixelSize: Theme.widget.fontSizeSmall
                    }
                }
            }
        }
    }

    // Brightness — the screen's light; the wheel steps it, a click opens the power page
    property Component _brightness: Component {
        BarChip {
            panelId:        "side-right"
            panelContentId: "power"
            panelContent:   bar._rightPanelContent
            content: Component {
                BrightnessWidget {
                    available: Brightness.available
                    percent:   Brightness.percent
                    onStepped: steps => Brightness.step(steps)
                }
            }
        }
    }

    // Battery — opens the power page
    property Component _battery: Component {
        BarChip {
            panelId:        "side-right"
            panelContentId: "power"
            panelContent:   bar._rightPanelContent
            content: Component {
                Row {
                    spacing: 4
                    // The profile, where it is not the balanced one.
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: Battery.profile === "power-saver" || Battery.profile === "performance"
                        text: Battery.profile === "power-saver" ? "󰌪" : "󰓅"
                        color: Battery.profile === "power-saver" ? Theme.colors.primary : Theme.widget.colorWarn
                        font.family:    Theme.widget.fontFamily
                        font.pixelSize: Theme.widget.fontSizeSmall
                    }
                    BatteryIndicator {
                        anchors.verticalCenter: parent.verticalCenter
                        present:     Battery.present
                        percent:     Battery.percent
                        charging:    Battery.charging
                        full:        Battery.full
                        powerNow:    Battery.powerNow
                        timeToFull:  Battery.timeToFull
                        timeToEmpty: Battery.timeToEmpty
                    }
                }
            }
        }
    }

    // Clock — opens the right panel at its calendar and notifications
    property Component _clock: Component {
        BarChip {
            panelId:        "side-right"
            panelContentId: "clock"
            panelContent:   bar._rightPanelContent
            content: Component {
                Row {
                    spacing: 8
                    DateTimeView {
                        anchors.verticalCenter: parent.verticalCenter
                        hours:   DateTime.hours
                        minutes: DateTime.minutes
                        seconds: DateTime.seconds
                        date:    DateTime.date
                    }
                    // What came and is not seen yet; a struck bell under do-not-disturb.
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: Notifications.unseen > 0 || Notifications.dnd
                        text: Notifications.dnd ? "󰂛" : "󰂚 " + Notifications.unseen
                        color: Notifications.dnd ? Theme.widget.textColorDim : Theme.colors.primary
                        font.family: Theme.widget.fontFamily
                        font.pixelSize: Theme.widget.fontSizeSmall
                        font.bold: !Notifications.dnd
                    }
                }
            }
        }
    }

    // Tray
    property Component _tray: Component {
        BarChip {
            content: Component {
                TrayBar { model: TrayService.items }
            }
        }
    }

    // Power — the session menu in the middle of the screen, at the right end; struck through while
    // the host is kept awake
    property Component _power: Component {
        BarChip {
            id: powerChip
            content: Component {
                Text {
                    text: SessionService.keepAwake ? "󰅶" : "󰐥"
                    color: SessionService.keepAwake ? Theme.colors.primary : Theme.widget.textColor
                    font.family:    Theme.widget.fontFamily
                    font.pixelSize: Theme.widget.fontSize
                    MouseArea {
                        anchors.fill: parent
                        anchors.margins: -8
                        cursorShape: Qt.PointingHandCursor
                        onClicked: SessionMenu.toggle(powerChip._resolvedScreen)
                    }
                }
            }
        }
    }

    // ── The catalogue: id → { chip, relevant, alert } ──────────────────────────
    // `relevant()` — it has something to show (none: always); `alert()` — 1 or 2 where it has something
    // to say, for the "…" a gadget given way is behind. Names, glyphs, zones and priorities: BarConfig.
    readonly property var catalog: ({
        "launcher": { "chip": bar._launcher },
        "desktops": { "chip": bar._desktops, "relevant": () => VirtualDesktops.available },
        "scratchpads": { "chip": bar._scratchpads, "relevant": () => VirtualDesktops.available && VirtualDesktops.scratchpads.length > 0 },
        "storage": { "chip": bar._storage, "relevant": () => StorageService.drives.length > 0, "alert": () => StorageService.drives.some(d => d.failing) ? 2 : 0 },
        "media": { "chip": bar._media, "relevant": () => MediaService.available, "alert": () => MediaService.playing ? 1 : 0 },
        "camera": { "chip": bar._camera, "relevant": () => CameraService.devices.length > 0 || CameraService.camera !== null || CameraService.recordingNow, "alert": () => CameraService.recordingNow ? 2 : 0 },
        "screen": { "chip": bar._screen, "relevant": () => ScreenService.ready, "alert": () => ScreenService.recordingNow ? 2 : 0 },
        "clipboard": { "chip": bar._clipboard, "relevant": () => ClipboardService.available },
        "cpu": { "chip": bar._cpu },
        "ram": { "chip": bar._ram },
        "sensors": { "chip": bar._sensors, "relevant": () => Sensors.present, "alert": () => Sensors.level === "critical" ? 2 : Sensors.level === "high" ? 1 : 0 },
        "network": { "chip": bar._network },
        "audio": { "chip": bar._audio },
        "wifi": { "chip": bar._wifi },
        "bluetooth": { "chip": bar._bluetooth, "relevant": () => BluetoothService.available, "alert": () => BluetoothService.pairing !== null || BluetoothService.offers.length > 0 ? 1 : 0 },
        "health": { "chip": bar._health, "relevant": () => HealthService.failed.length > 0, "alert": () => HealthService.failed.length > 0 ? 2 : 0 },
        "containers": { "chip": bar._containers, "relevant": () => ContainersService.running > 0 },
        "updates": { "chip": bar._updates, "relevant": () => UpdatesService.count > 0 || UpdatesService.reboot, "alert": () => UpdatesService.reboot ? 1 : 0 },
        "printers": { "chip": bar._printers, "relevant": () => PrintersService.jobs.length > 0 || PrintersService.troubled > 0, "alert": () => PrintersService.troubled > 0 ? 2 : PrintersService.jobs.length > 0 ? 1 : 0 },
        "keyboard": { "chip": bar._keyboard, "relevant": () => KeyboardService.layouts.length > 1 },
        "weather": { "chip": bar._weather, "relevant": () => WeatherService.available },
        "brightness": { "chip": bar._brightness, "relevant": () => Brightness.available },
        "battery": { "chip": bar._battery },
        "clock": { "chip": bar._clock },
        "tray": { "chip": bar._tray },
        "power": { "chip": bar._power, "relevant": () => SessionService.ready }
    })

    leftContent:   Component { BarZone { zone: "left";   catalog: bar.catalog } }
    centerContent: Component { BarZone { zone: "center"; catalog: bar.catalog } }
    rightContent:  Component { BarZone { zone: "right";  catalog: bar.catalog } }
}
