pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Io

import qs.services

// ScreenIpc — a still or a recording, for the keys (Hyprland, hyprland.lua):
//   hl.bind("Print", hl.dsp.exec_cmd("qs ipc -p <shell> call screen shot area"))
//   qs ipc call screen shot <screen|area|all> | record <screen|area|all> | stop | bubble
// "screen" is the screen Hyprland has focused. A record while one is made stops it.
IpcHandler {
    target: "screen"
    function shot(target: string): void {
        ScreenService.setOption("target", target || "screen")
        ScreenService.shot(Screens.focused()?.name ?? "")
    }
    function record(target: string): void {
        if (ScreenService.recordingNow) {
            ScreenService.stopRecording()
            return
        }
        ScreenService.setOption("target", target || "screen")
        ScreenService.startRecording(Screens.focused()?.name ?? "")
    }
    function stop(): void { ScreenService.stopRecording() }
    function bubble(): string { return ScreenBubble.openOn(Screens.focused()?.name ?? "") }
}
