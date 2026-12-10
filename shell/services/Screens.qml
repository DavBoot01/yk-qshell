pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Hyprland

// Screens — which of the screens is the one at hand.
Singleton {
    // The screen of the monitor Hyprland has focused; the first screen without one; null with none.
    // Read in a binding, it follows the focus.
    function focused(): var {
        return Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name)
            ?? Quickshell.screens[0] ?? null
    }
}
