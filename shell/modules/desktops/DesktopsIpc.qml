pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Io

import qs.services

// DesktopsIpc — the desktops from a key or a script:
//   qs ipc call desktops identify     a card on every monitor with its slot and its desktop, for a few seconds
//   qs ipc call desktops overview     the desktops as miniatures, with their windows
//   qs ipc call desktops pick next    the same, as SUPER+TAB: the next desktop chosen ("prev" the previous one),
//                                     each call the next; letting go of SUPER goes there
//   qs ipc call desktops windows next the desktop's windows to choose one, as ALT+TAB: each call the next
//                                     ("prev" the previous one), letting go of ALT or SUPER focuses it;
//                                     "toggle" opens it to stay, chosen with the arrows and Enter
//   qs ipc call desktops layout next  the current desktop's next layout ("prev" the previous one; a name,
//                                     dwindle, master, scrolling or monocle, that one; "reset" as configured)
// Hyprland example binding (hyprland.lua):
//   hl.bind("SUPER + ALT + I", hl.dsp.exec_cmd("qs ipc -p <shell> call desktops identify"))
IpcHandler {
    target: "desktops"
    function identify(): void { DesktopOverlay.identify() }
    function overview(): void { Overview.toggle() }
    function pick(which: string): void {
        if (which === "" || which === "next")
            Overview.next()
        else if (which === "prev")
            Overview.prev()
        else
            console.warn("[desktops] Unknown pick action:", which)
    }
    function windows(which: string): void {
        if (which === "" || which === "next")
            WindowSwitcher.next()
        else if (which === "prev")
            WindowSwitcher.prev()
        else if (which === "toggle")
            WindowSwitcher.toggle()
        else
            console.warn("[desktops] Unknown windows action:", which)
    }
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
