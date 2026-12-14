pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Io

import qs.services

// DesktopsIpc — the desktops from a key or a script:
//   qs ipc call desktops identify     a card on every monitor with its slot and its desktop, for a few seconds
//   qs ipc call desktops overview     the desktops as miniatures, with their windows
//   qs ipc call desktops layout next  the current desktop's next layout ("prev" the previous one; a name,
//                                     dwindle, master, scrolling or monocle, that one; "reset" as configured)
// Hyprland example binding (hyprland.lua):
//   hl.bind("SUPER + ALT + I", hl.dsp.exec_cmd("qs ipc -p <shell> call desktops identify"))
IpcHandler {
    target: "desktops"
    function identify(): void { DesktopOverlay.identify() }
    function overview(): void { Overview.toggle() }
    function layout(which: string): void {
        const desktop = VirtualDesktops.active
        if (which === "" || which === "next")
            VirtualDesktops.cycleLayout(desktop, 1)
        else if (which === "prev")
            VirtualDesktops.cycleLayout(desktop, -1)
        else if (which === "reset")
            VirtualDesktops.resetProperties(desktop, ["layout"])
        else if (VirtualDesktops.layouts.includes(which))
            VirtualDesktops.setProperties(desktop, { "layout": which })
        else
            console.warn("[desktops] Unknown layout:", which)
    }
}
