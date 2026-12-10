//@ pragma UseQApplication
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

import qs
import qs.themes
import qs.services
import qs.modules.barconfig
import qs.modules.notifications
import qs.modules.desktops
import qs.modules.audio
import qs.modules.bluetooth
import qs.modules.session
import qs.modules.toasts
import qs.modules.clipboard
import qs.modules.network
import qs.modules.storage
import qs.modules.processes
import qs.modules.health
import qs.modules.oci
import qs.modules.camera
import qs.modules.media
import qs.modules.screen
import qs.modules.lock
import qs.modules.display
import qs.modules.updates
import qs.modules.weather
import qs.modules.printers
import qs.main_containers

ShellRoot {
    id: root

    Scope {
        // Always-visible panels
        Bar {}

        // Center-pill overlay dropdown
        CenterDropdown {}

        // Right side panel (audio / wifi) — content comes from PanelManager
        SidePanelRight {}

        // Middle-of-the-screen panel (the launcher) — content comes from PanelManager
        CenterOverlay {}

        // The speech bubble — content comes from PanelManager, through a module's BubbleMenu
        BubblePanel {}

        // Notifications over the screen as they come, from the Plugin that is the session's server
        PopupStack { name: "notifications"; vertical: "top"; horizontal: "right"; NotificationPopups {} }

        // Files over Bluetooth: an offer to answer, a file received, sent or failed
        PopupStack { name: "bluetooth-files"; vertical: "bottom"; horizontal: "right"; TransferPopups {} }

        // What the power and the session say as it happens, and a level changed from a key
        PopupStack { name: "toasts"; vertical: "top"; horizontal: "center"; Toasts {} }

        // The wallpaper of the desktop each monitor shows, and the card that tells slots and desktops apart
        EveryScreen { name: "wallpaper"; layer: WlrLayer.Background; content: Wallpapers.view }
        EveryScreen { name: "desktops"; fill: false; content: DesktopOverlay.view }

        // Over a whole monitor: the desktops' overview, the screenshot's editor
        ScreenOverlay { name: "overview"; screen: Overview.screen; content: Overview.view }
        ScreenOverlay { name: "screen-editor"; content: ScreenEditor.view }

        // The session's lock, drawn over every monitor while LockService.locked
        SessionLock { content: Component { LockView {} } }

        // ── Bar IPC ───────────────────────────────────────────────────────────
        // Control bar visibility from the compositor or external tools:
        //   qs ipc call myshell bar toggle
        //   qs ipc call myshell bar open
        //   qs ipc call myshell bar close
        //
        // Hyprland example bindings (hyprland.conf):
        //   bind = SUPER, F1, exec, qs ipc call myshell bar toggle
        IpcHandler {
            target: "bar"
            function toggle(): void { GlobalStates.barOpen = !GlobalStates.barOpen }
            function open():   void { GlobalStates.barOpen = true }
            function close():  void { GlobalStates.barOpen = false }
            // Its settings; the gadgets behind a zone's "…"; a gadget's way; the layout as BarConfig holds it.
            function settings(): void { BarSettings.toggle(BarSettings.focusedScreen()) }
            function more(zone: string): string { return BarOverflow.openOn(BarSettings.focusedScreen()?.name ?? "", zone) }
            function mode(id: string, mode: string): void { BarConfig.setMode(id, mode) }
            function layout(): string {
                return BarConfig.zones.map(z => z + ": " + BarConfig.layout[z]
                    .map(e => e.id + (e.mode === "auto" ? "" : "=" + e.mode)).join(" ")).join("\n")
            }
        }

        // ── Theme IPC ─────────────────────────────────────────────────────────
        //   qs ipc call theme set catppuccin-latte
        //   qs ipc call theme list
        IpcHandler {
            target: "theme"
            function set(name: string): string {
                return Theme.select(name) ? "" : `no theme "${name}": ${Theme.names.join(", ")}`
            }
            function list(): string { return Theme.names.join("\n") }
        }

        // ── Desktops IPC ──────────────────────────────────────────────────────
        // A card on every monitor with its slot and its desktop, for a few seconds:
        //   qs ipc call desktops identify
        // The desktops as miniatures, with their windows, dragged from one slot or desktop to another:
        //   qs ipc call desktops overview
        // Hyprland example binding (hyprland.lua):
        //   hl.bind("SUPER + ALT + I", hl.dsp.exec_cmd("qs ipc -p <shell> call desktops identify"))
        IpcHandler {
            target: "desktops"
            function identify(): void { DesktopOverlay.identify() }
            function overview(): void { Overview.toggle() }
        }

        // ── Mixer IPC ─────────────────────────────────────────────────────────
        // The audio mixer in the middle of the screen, on the monitor Hyprland has focused:
        //   qs ipc call mixer toggle
        //   qs ipc call mixer open <playback|recording|outputs|inputs|cards>
        IpcHandler {
            target: "mixer"
            function toggle(): void { Mixer.toggle(Mixer.focusedScreen()) }
            function open(view: string): void { Mixer.open(Mixer.focusedScreen(), view) }
            function close(): void { if (Mixer.opened) PanelManager.close() }
        }

        // ── Bluetooth manager IPC ─────────────────────────────────────────────
        // The Bluetooth manager in the middle of the screen, on the monitor Hyprland has focused:
        //   qs ipc call bluetooth toggle
        //   qs ipc call bluetooth open <devices|nearby|adapter>
        IpcHandler {
            target: "bluetooth"
            function toggle(): void { BluetoothManager.toggle(BluetoothManager.focusedScreen()) }
            function open(view: string): void { BluetoothManager.open(BluetoothManager.focusedScreen(), view) }
            function close(): void { if (BluetoothManager.opened) PanelManager.close() }
            // Choose files to send to a device: qs ipc call bluetooth send AA:BB:CC:DD:EE:FF
            function send(address: string): void { BluetoothManager.chooseFor(address, BluetoothManager.focusedScreen()) }
        }

        // ── Brightness IPC ────────────────────────────────────────────────────
        // The screen's light, for the keys (Hyprland: bindel = , XF86MonBrightnessUp, exec, …):
        //   qs ipc call brightness up | down          one step
        //   qs ipc call brightness set <0-100>
        //   qs ipc call brightness keyboardUp | keyboardDown
        // The power profile:  qs ipc call power profile <power-saver|balanced|performance> | cycle
        IpcHandler {
            target: "power"
            function profile(name: string): void { Battery.setProfile(name) }
            function cycle(): void { Battery.cycleProfile() }
            function get(): string { return Battery.profile }
        }

        IpcHandler {
            target: "brightness"
            function up(): void { Brightness.step(1); Brightness.announced() }
            function down(): void { Brightness.step(-1); Brightness.announced() }
            function set(percent: int): void { Brightness.set(percent); Brightness.announced() }
            function get(): int { return Brightness.percent }
            function keyboardUp(): void { if (Brightness.keyboard) Brightness.stepLight(Brightness.keyboard.id, 1) }
            function keyboardDown(): void { if (Brightness.keyboard) Brightness.stepLight(Brightness.keyboard.id, -1) }
        }

        // ── Session IPC ───────────────────────────────────────────────────────
        // The network manager in the middle of the screen:
        //   qs ipc call network manager | wifi
        IpcHandler {
            target: "network"
            function manager(): void { NetworkMenu.toggle(NetworkMenu.focusedScreen()) }
            function wifi(): void { NetworkMenu.open(NetworkMenu.focusedScreen(), "wifi") }
            // A VPN up or down, by its name; with none, the first
            function vpn(name: string): void { NetworkSettings.toggleVpnNamed(name) }
        }

        // The clipboard's history in the middle of the screen:
        //   qs ipc call clipboard menu
        IpcHandler {
            target: "clipboard"
            function menu(): void { ClipboardMenu.toggle(ClipboardMenu.focusedScreen()) }
            function pause(): void { ClipboardService.pause(!ClipboardService.paused) }
        }

        // The storage manager in the middle of the screen:
        //   qs ipc call storage open | drives | space | health | bubble (the drives in a bubble at the bar)
        IpcHandler {
            target: "storage"
            function open(): void { StorageMenu.toggle(StorageMenu.focusedScreen()) }
            function drives(): void { StorageMenu.open(StorageMenu.focusedScreen(), "drives") }
            function space(): void { StorageMenu.open(StorageMenu.focusedScreen(), "space") }
            function health(): void { StorageMenu.open(StorageMenu.focusedScreen(), "health") }
            function bubble(): string { return StorageBubble.openOn(StorageMenu.focusedScreen()?.name ?? "") }
        }

        // The processes in the middle of the screen:
        //   qs ipc call processes open | cpu | memory
        IpcHandler {
            target: "processes"
            function open(): void { ProcessesMenu.toggle(ProcessesMenu.focusedScreen()) }
            function cpu(): void { ProcessesMenu.open(ProcessesMenu.focusedScreen(), "cpu") }
            function memory(): void { ProcessesMenu.open(ProcessesMenu.focusedScreen(), "memory") }
        }

        // The services and the journal in the middle of the screen:
        //   qs ipc call health open | services | logs
        IpcHandler {
            target: "health"
            function open(): void { HealthMenu.toggle(HealthMenu.focusedScreen()) }
            function services(): void { HealthMenu.open(HealthMenu.focusedScreen(), "services") }
            function logs(): void { HealthMenu.open(HealthMenu.focusedScreen(), "logs") }
        }

        // The containers and images in the middle of the screen:
        //   qs ipc call containers open | images
        IpcHandler {
            target: "containers"
            function open(): void { ContainersMenu.toggle(ContainersMenu.focusedScreen()) }
            function images(): void { ContainersMenu.open(ContainersMenu.focusedScreen(), "images") }
        }

        // ── Screen IPC ────────────────────────────────────────────────────────
        // A still or a recording, for the keys (Hyprland, hyprland.lua):
        //   hl.bind("Print", hl.dsp.exec_cmd("qs ipc -p <shell> call screen shot area"))
        //   qs ipc call screen shot <screen|area|all> | record <screen|area|all> | stop | bubble
        // "screen" is the screen Hyprland has focused. A record while one is made stops it.
        IpcHandler {
            target: "screen"
            function shot(target: string): void {
                ScreenService.setOption("target", target || "screen")
                ScreenService.shot(CameraMenu.focusedScreen()?.name ?? "")
            }
            function record(target: string): void {
                if (ScreenService.recordingNow) {
                    ScreenService.stopRecording()
                    return
                }
                ScreenService.setOption("target", target || "screen")
                ScreenService.startRecording(CameraMenu.focusedScreen()?.name ?? "")
            }
            function stop(): void { ScreenService.stopRecording() }
            function bubble(): string { return ScreenBubble.openOn(CameraMenu.focusedScreen()?.name ?? "") }
        }

        // ── Media IPC ─────────────────────────────────────────────────────────
        // The player at hand, for the keys (Hyprland, hyprland.lua):
        //   hl.bind("XF86AudioPlay", hl.dsp.exec_cmd("qs ipc -p <shell> call media playPause"))
        //   qs ipc call media playPause | next | previous | stop | bubble
        // A key's change shows the player for a moment.
        IpcHandler {
            target: "media"
            function playPause(): void { MediaService.playPause(""); MediaService.announced("play-pause") }
            function next(): void { MediaService.next(""); MediaService.announced("next") }
            function previous(): void { MediaService.previous(""); MediaService.announced("previous") }
            function stop(): void { MediaService.stop("") }
            function bubble(): string { return MediaBubble.openOn(CameraMenu.focusedScreen()?.name ?? "") }
            function status(): string {
                const p = MediaService.player
                return p ? p.identity + " · " + p.status + " · " + MediaService.title + " · " + MediaService.artist : "no player"
            }
        }

        // A look through the camera in the middle of the screen:
        //   qs ipc call camera open | view <camera|basic|exposure|color|advanced|profiles>
        //   qs ipc call camera apply <profile> | save <name> | profiles
        //   qs ipc call camera bubble | photo | record
        IpcHandler {
            target: "camera"
            function open(): void { CameraMenu.toggle(CameraMenu.focusedScreen()) }
            function view(name: string): void { CameraMenu.open(CameraMenu.focusedScreen(), name) }
            // A profile of the camera captured, by its name: before a call, from a key or a script.
            function apply(name: string): string {
                if (!CameraService.profiles.some(p => p.name === name))
                    return "no profile " + name + " for " + (CameraService.camera?.name ?? "the camera")
                CameraService.applyProfile(name)
                return "applying " + name
            }
            function save(name: string): string {
                if (CameraService.controls.length === 0)
                    return "the controls are not read yet: open the camera once"
                CameraService.saveProfile(name)
                return "saved " + name
            }
            function bubble(): string { return CameraBubble.openOn(CameraMenu.focusedScreen()?.name ?? "") }
            // A still, a recording started or stopped: each after its delay, as the bubble's buttons.
            function photo(): void { CameraService.photo() }
            function record(): string {
                if (CameraService.recordingNow) {
                    CameraService.stopRecording()
                    return "stopping"
                }
                CameraService.startRecording()
                return "recording in " + CameraService.recordDelay + " s"
            }
            function profiles(): string { return CameraService.profiles.map(p => p.name + (p.atLogin ? " (at start)" : "")).join("\n") }
        }

        // The session menu in the middle of the screen, and its actions straight from a key:
        //   qs ipc call session menu
        //   qs ipc call session lock | suspend | keepAwake
        // Log out, reboot and power off go through the menu, which asks once more.
        IpcHandler {
            target: "session"
            function menu(): void { SessionMenu.toggle(SessionMenu.focusedScreen()) }
            function lock(): void { LockService.lock() }
            function suspend(): void { SessionService.suspend() }
            function keepAwake(): void { SessionService.setKeepAwake(!SessionService.keepAwake) }
        }

        // ── Super-key tracking ────────────────────────────────────────────────
        // Set GlobalStates.superDown from Hyprland IPC when the Meta key is held.
        // Example (hyprland.conf):
        //   bind = SUPER, catchall, exec, qs ipc call myshell superDown press
        //   bindr = SUPER, Super_L, exec, qs ipc call myshell superDown release
        // The monitors, the night light, idleness and the keyboard:
        //   qs ipc call display open [monitors|night|idle|keyboard]
        //   qs ipc call display night            — the night light on and off
        //   qs ipc call display sleep | wake     — every monitor (DPMS)
        //   qs ipc call display idle             — idleness on and off
        IpcHandler {
            target: "display"
            function open(view: string): void { DisplayMenu.open(DisplayMenu.focusedScreen(), view || "monitors") }
            function night(): void { DisplayService.toggleNight() }
            function sleep(): void { DisplayService.power(false, "") }
            function wake(): void { DisplayService.power(true, "") }
            function idle(): void { IdleService.set("enabled", !IdleService.enabled) }
        }

        // The keyboard's layout:  qs ipc call keyboard next | previous
        IpcHandler {
            target: "keyboard"
            function next(): void { KeyboardService.next() }
            function previous(): void { KeyboardService.previous() }
        }

        // What waits to be installed:  qs ipc call updates open [packages|news] | check | upgrade
        IpcHandler {
            target: "updates"
            function open(view: string): void { UpdatesMenu.open(UpdatesMenu.focusedScreen(), view || "packages") }
            function check(): void { UpdatesService.check() }
            function upgrade(): void { UpdatesService.upgrade() }
        }

        // The weather:  qs ipc call weather open [now|place]
        IpcHandler {
            target: "weather"
            function open(view: string): void { WeatherMenu.open(WeatherMenu.focusedScreen(), view || "now") }
        }

        // The printers:  qs ipc call printers open [printers|jobs]
        IpcHandler {
            target: "printers"
            function open(view: string): void { PrintersMenu.open(PrintersMenu.focusedScreen(), view || "printers") }
        }

        IpcHandler {
            target: "superDown"
            function press():   void { GlobalStates.superDown = true }
            function release(): void { GlobalStates.superDown = false }
        }
    }

    // Bootstrap: singletons are created lazily on first reference, so touching
    // them here makes startup eager and the dependency list auditable.
    // initialize() is idempotent (services also call it from Component.onCompleted).
    Component.onCompleted: {
        Translation.initialize()
        SystemInfo.initialize()
        SystemStats.initialize()
        Network.initialize()
        Battery.initialize()
        Brightness.initialize()
        SessionService.initialize()
        LockService.initialize()
        IdleService.initialize()
        DisplayService.initialize()
        KeyboardService.initialize()
        UpdatesService.initialize()
        WeatherService.initialize()
        PrintersService.initialize()
        StorageService.initialize()
        CameraService.initialize()
        HealthService.initialize()
        ContainersService.initialize()
        ClipboardService.initialize()
        NetworkSettings.initialize()
        TrayService.initialize()
        VirtualDesktops.initialize()
        AudioService.initialize()
        MediaService.initialize()
        ScreenService.initialize()
        WiFiService.initialize()
        BluetoothService.initialize()
        Notifications.initialize()
        AppLauncher.initialize()
    }

}
