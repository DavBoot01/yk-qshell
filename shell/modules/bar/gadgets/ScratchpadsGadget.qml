pragma ComponentBehavior: Bound

import QtQuick

import qs.services
import qs.containers
import qs.modules.desktops

// ScratchpadsGadget — Scratchpads of the current desktop (hyprland-vdm 0.10): hidden when none is declared
BarChip {
    content: Component {
        ScratchpadIndicator {
            // Those of the desktop shown: open on a monitor, and the windows each holds.
            scratchpads: {
                if (!VirtualDesktops.available)
                    return []
                const desktop = VirtualDesktops.current?.index ?? 0
                const here = VirtualDesktops.current?.scratchpads ?? []
                return VirtualDesktops.scratchpads.map(p => ({
                    "name": p.name,
                    "open": VirtualDesktops.slots.some(s => s.scratchpad
                        && s.scratchpad.name === p.name && s.scratchpad.desktop === desktop),
                    "windows": here.find(h => h.name === p.name)?.windows ?? 0
                }))
            }
            onToggle: name => VirtualDesktops.toggleScratchpad(name)
            onMoveWindow: name => VirtualDesktops.moveToScratchpad(name, "")
        }
    }
}
