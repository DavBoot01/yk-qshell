pragma ComponentBehavior: Bound

import QtQuick

import qs.widgets
import qs.modules.desktops
import qs.containers

// DesktopsGadget — Virtual desktops (hyprland-vdm): hidden when the service is unavailable
BarChip {
    content: Component {
        DesktopIndicator {
            onOptionsRequested: (desktop, anchor) => DesktopOptions.open(anchor, desktop)
        }
    }
}
