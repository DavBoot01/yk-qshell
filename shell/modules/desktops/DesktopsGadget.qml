pragma ComponentBehavior: Bound

import QtQuick

import qs.services
import qs.containers

// DesktopsGadget — Virtual desktops (hyprland-vdm): hidden when the service is unavailable
BarChip {
    content: Component {
        DesktopIndicator {
            desktops: VirtualDesktops.available ? VirtualDesktops.desktops : []
            perRow: Appearance.desktopsPerRow
            onSwitchTo: desktop => VirtualDesktops.switchTo(desktop)
            onStep: by => by > 0 ? VirtualDesktops.next() : VirtualDesktops.prev()
            onOptionsRequested: (desktop, anchor) => DesktopOptions.open(anchor, desktop)
        }
    }
}
