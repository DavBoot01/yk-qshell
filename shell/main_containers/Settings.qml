pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io

import qs.services
import qs.containers
import qs.modules.network
import qs.modules.bluetooth
import qs.modules.display
import qs.modules.audio
import qs.modules.printers
import qs.modules.updates
import qs.modules.health
import qs.modules.oci
import qs.modules.barconfig
import qs.modules.appearance
import qs.modules.lock
import qs.modules.power

// Settings — which managers are sections of the settings (SettingsPanel, in CenterOverlay), in the order
// they are listed: each names its own section, title, glyph and group (CenterMenu). One in shell.qml.
//
//   qs ipc call settings open <section>   the settings on a section ("" the last shown): network,
//                                         bluetooth, display, sound, printers, power, updates, health,
//                                         containers, appearance, lock, bar
//   qs ipc call settings sections         the sections, one a line
Scope {
    Component.onCompleted: PanelManager.registerSections([
        NetworkMenu, BluetoothManager,
        DisplayMenu, Mixer, PrintersMenu,
        PowerMenu, UpdatesMenu, HealthMenu, ContainersMenu,
        AppearanceMenu, LockMenu, BarSettings
    ], panel)

    property Component panel: Component {
        SettingsPanel {
            host: SystemInfo.hostname || Quickshell.env("HOSTNAME") || ""
            live: Yoke.attached
        }
    }

    IpcHandler {
        target: "settings"

        function open(section: string): void {
            if (section !== "" && !PanelManager.sections.some(m => m.section === section)) {
                console.warn("[Settings] Unknown section:", section)
                return
            }
            if (PanelManager.isOpen("center-overlay", "settings") && (section === "" || section === PanelManager.section))
                PanelManager.close()
            else
                PanelManager.openSettings(section, PanelManager.focusedScreen())
        }
        function sections(): string { return PanelManager.sections.map(m => m.section).join("\n") }
    }
}
