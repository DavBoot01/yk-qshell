pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io

import qs
import qs.services
import qs.main_containers
import qs.modules.barconfig
import qs.modules.audio
import qs.modules.bluetooth
import qs.modules.camera
import qs.modules.clipboard
import qs.modules.clock
import qs.modules.desktops
import qs.modules.display
import qs.modules.health
import qs.modules.launcher
import qs.modules.media
import qs.modules.network
import qs.modules.oci
import qs.modules.power
import qs.modules.printers
import qs.modules.screen
import qs.modules.sensors
import qs.modules.session
import qs.modules.storage
import qs.modules.system
import qs.modules.tray
import qs.modules.updates
import qs.modules.weather

// Bar — what the bar shows: its gadgets, by zone, and its IPC. The windows, the tabs and the pills are
// BarContainer's, in containers/.
//
// ── The gadgets ───────────────────────────────────────────────────────────────
// Every gadget is its module's (AudioGadget in modules/audio…), and `catalog` says when each has something to show and
// something to say. Which zone each goes in, in what order and how (auto, always, in the "…" bubble, off) is
// BarConfig's, kept in ~/.config/yk-qshell/bar.json and changed in the bar's settings (BarSettings); each
// zone (BarZone) lays its gadgets out, and where its monitor leaves too little room, puts those of lowest
// priority behind a "…" (BarOverflow).
//
// The panels the gadgets open hold their own pages (CenterDropdown, SidePanelRight): a gadget names the
// page alone, or the manager (CenterMenu) it opens.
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

    // ── The bar's own IPC ─────────────────────────────────────────────────────
    //   qs ipc call bar toggle | open | close          shown or hidden
    //   qs ipc call bar settings                       the bar's settings
    //   qs ipc call bar more <zone>                    the gadgets behind a zone's "…"
    //   qs ipc call bar mode <id> <auto|always|menu|off>
    //   qs ipc call bar layout                         the layout as BarConfig holds it
    IpcHandler {
        target: "bar"
        function toggle(): void { GlobalStates.barOpen = !GlobalStates.barOpen }
        function open():   void { GlobalStates.barOpen = true }
        function close():  void { GlobalStates.barOpen = false }
        // Its settings; the gadgets behind a zone's "…"; a gadget's way; the layout as BarConfig holds it.
        function settings(): void { BarSettings.toggle(Screens.focused()) }
        function more(zone: string): string { return BarOverflow.openOn(Screens.focused()?.name ?? "", zone) }
        // How many times its size the shell is drawn on a monitor: "1.5"; "" only says it.
        function scale(monitor: string, by: string): string {
            const s = Quickshell.screens.find(x => x.name === monitor)
            if (!s)
                return "no such monitor; there are: " + Quickshell.screens.map(x => x.name).join(", ")
            if (by !== "") {
                if (!(Number(by) > 0))
                    return "not a scale: " + by
                Appearance.setScale(s, Number(by))
            }
            return monitor + ": " + Appearance.scale(s)
        }
        function mode(id: string, mode: string): void { BarConfig.setMode(id, mode) }
        function layout(): string {
            return BarConfig.zones.map(z => z + ": " + BarConfig.layout[z]
                .map(e => e.id + (e.mode === "auto" ? "" : "=" + e.mode)).join(" ")).join("\n")
        }
    }

    // The launcher (modules/launcher): the favourites first, every application
    // once something is typed; on the monitor Hyprland has focused.
    IpcHandler {
        target: "launcher"

        function toggle(): void { Launcher.toggleFavorites(Launcher.focusedScreen()) }
        function open(): void { Launcher.showFavorites(Launcher.focusedScreen()) }
        function all(): void { Launcher.toggleAll(Launcher.focusedScreen()) }
        // Every application, the field holding `text`: "=" the calculator, ":" emoji, "/" files, ">" actions
        function query(text: string): void { Launcher.showAll(text, Launcher.focusedScreen()) }
        function close(): void { Launcher.close() }
    }

    IpcHandler {
        target: "panels"

        function toggle(name: string): void {
            // On the monitor Hyprland has focused, as every other panel opened from a key; in whichever
            // panel holds the page.
            if (!PanelManager.togglePage(name, PanelManager.focusedScreen()))
                console.warn("[Bar] Unknown panel:", name)
        }

        function close(): void { PanelManager.close() }
    }

    // ── The gadgets ───────────────────────────────────────────────────────────
    // Each one its module's, drawn where BarConfig puts it (BarZone) and in the "…" bubble
    // (BarOverflow).
    property Component _launcher:    Component { LauncherGadget {} }
    property Component _desktops:    Component { DesktopsGadget {} }
    property Component _scratchpads: Component { ScratchpadsGadget {} }
    property Component _storage:     Component { StorageGadget {} }
    property Component _media:       Component { MediaGadget {} }
    property Component _camera:      Component { CameraGadget {} }
    property Component _screen:      Component { ScreenGadget {} }
    property Component _clipboard:   Component { ClipboardGadget {} }
    property Component _system:      Component { SystemGadget {} }
    property Component _sensors:     Component { SensorsGadget {} }
    property Component _network:     Component { NetworkGadget {} }
    property Component _audio:       Component { AudioGadget {} }
    property Component _wifi:        Component { WifiGadget {} }
    property Component _bluetooth:   Component { BluetoothGadget {} }
    property Component _health:      Component { HealthGadget {} }
    property Component _containers:  Component { ContainersGadget {} }
    property Component _updates:     Component { UpdatesGadget {} }
    property Component _printers:    Component { PrintersGadget {} }
    property Component _keyboard:    Component { KeyboardGadget {} }
    property Component _weather:     Component { WeatherGadget {} }
    property Component _brightness:  Component { BrightnessGadget {} }
    property Component _battery:     Component { BatteryGadget {} }
    property Component _clock:       Component { ClockGadget {} }
    property Component _tray:        Component { TrayGadget {} }
    property Component _power:       Component { PowerGadget {} }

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
        "system": { "chip": bar._system },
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
