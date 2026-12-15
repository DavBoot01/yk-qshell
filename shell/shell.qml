//@ pragma UseQApplication
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

import qs
import qs.themes
import qs.services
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
import qs.modules.power
import qs.main_containers

ShellRoot {
    id: root

    Scope {
        // Always-visible panels
        Bar {}

        // Below the bar's centre: the system, the sensors and the network, its own pages
        CenterDropdown {}

        // Below the bar's right side: audio, Wi-Fi, Bluetooth, the clock and power, its own pages
        SidePanelRight {}

        // Middle-of-the-screen panel (the launcher, the managers) — content comes from PanelManager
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
        ScreenOverlay { name: "overview"; fullScreen: true; screen: Overview.screen; active: Overview.wanted; content: Overview.view }
        ScreenOverlay { name: "window-switcher"; fullScreen: true; screen: WindowSwitcher.screen; active: WindowSwitcher.wanted; content: WindowSwitcher.view }
        ScreenOverlay { name: "screen-editor"; active: ScreenEditor.opened; content: ScreenEditor.view }
        ScreenOverlay { name: "lock-preview"; fullScreen: true; screen: LockPreview.screen; active: LockPreview.wanted; content: LockPreview.view }

        // The managers that are sections of the settings, in their order
        Settings {}

        // The session's lock, drawn over every monitor while LockService.locked
        SessionLock { content: Component { LockView {} } }

        // ── IPC ───────────────────────────────────────────────────────────────
        // Each subject's commands are its module's (qs ipc call <target> …); the bar's, the launcher's and
        // the panels' are Bar's; the theme's ThemeIpc's.
        ThemeIpc {}
        DesktopsIpc {}
        MixerIpc {}
        BluetoothIpc {}
        PowerIpc {}
        BrightnessIpc {}
        DisplayIpc {}
        KeyboardIpc {}
        NetworkIpc {}
        ClipboardIpc {}
        StorageIpc {}
        ProcessesIpc {}
        HealthIpc {}
        ContainersIpc {}
        ScreenIpc {}
        MediaIpc {}
        CameraIpc {}
        SessionIpc {}
        UpdatesIpc {}
        WeatherIpc {}
        PrintersIpc {}

        // ── Super-key tracking ────────────────────────────────────────────────
        // Set GlobalStates.superDown from Hyprland IPC when the Meta key is held.
        // Example (hyprland.conf):
        //   bind = SUPER, catchall, exec, qs ipc call myshell superDown press
        //   bindr = SUPER, Super_L, exec, qs ipc call myshell superDown release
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
