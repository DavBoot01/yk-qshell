//@ pragma UseQApplication
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

import qs
import qs.themes
import qs.services
import qs.containers
import qs.modules.bar
import qs.modules.notifications
import qs.modules.desktops
import qs.modules.audio
import qs.modules.bluetooth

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

        // Notifications over the screen as they come, from the Plugin that is the session's server
        NotificationPopups {}

        // Files over Bluetooth: an offer to answer, a file received, sent or failed
        TransferPopups {}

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
        }

        // ── Theme IPC ─────────────────────────────────────────────────────────
        //   qs ipc call theme set catppuccin-latte
        //   qs ipc call theme list
        IpcHandler {
            target: "theme"
            function set(name: string): void { Theme.themeName = name }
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
        TrayService.initialize()
        VirtualDesktops.initialize()
        DesktopOverlay.initialize()
        Wallpapers.initialize()
        AudioService.initialize()
        WiFiService.initialize()
        BluetoothService.initialize()
        Notifications.initialize()
        AppLauncher.initialize()
    }

}
