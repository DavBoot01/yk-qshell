pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell

import qs.modules.center
import qs.modules.rightpanel

// BarPanels — the two panels the bar's gadgets share, each ONE Component: the centre carousel (system,
// sensors, network) and the right panel (audio, Wi-Fi, Bluetooth, clock, power). A Loader compares
// Components by reference, so every gadget handing the same one keeps the panel alive while it changes
// page, instead of destroying and building it again.
Singleton {
    readonly property Component carousel:   Component { CenterCarousel {} }
    readonly property Component rightPanel: Component { RightPanel {} }
}
