pragma ComponentBehavior: Bound

import QtQuick

import qs.widgets
import qs.services
import qs.containers
import qs.modules.launcher
import qs.functions

// LauncherGadget — the favourites in the middle of the screen, every
// application once something is typed; a click again closes it
BarChip {
    id: launcherChip
    content: Component {
        LauncherButton {
            iconSource:  AssetUtils.pathDistroLogo(SystemInfo.distroId)
            onActivated: Launcher.toggle(launcherChip._resolvedScreen)
        }
    }
}
