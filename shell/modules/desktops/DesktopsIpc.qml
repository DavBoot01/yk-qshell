pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Io


// DesktopsIpc — the desktops from a key or a script:
//   qs ipc call desktops identify     a card on every monitor with its slot and its desktop, for a few seconds
//   qs ipc call desktops overview     the desktops as miniatures, with their windows
// Hyprland example binding (hyprland.lua):
//   hl.bind("SUPER + ALT + I", hl.dsp.exec_cmd("qs ipc -p <shell> call desktops identify"))
IpcHandler {
    target: "desktops"
    function identify(): void { DesktopOverlay.identify() }
    function overview(): void { Overview.toggle() }
}
