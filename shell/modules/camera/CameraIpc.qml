pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Io

import qs.services

// CameraIpc — a look through the camera in the middle of the screen:
//   qs ipc call camera open | view <camera|basic|exposure|color|advanced|profiles>
//   qs ipc call camera apply <profile> | save <name> | profiles
//   qs ipc call camera bubble | photo | record
IpcHandler {
    target: "camera"
    function open(): void { CameraMenu.toggle(Screens.focused()) }
    function view(name: string): void { CameraMenu.open(Screens.focused(), name) }
    // A profile of the camera captured, by its name: before a call, from a key or a script.
    function apply(name: string): string {
        if (!CameraService.profiles.some(p => p.name === name))
            return "no profile " + name + " for " + (CameraService.camera?.name ?? "the camera")
        CameraService.applyProfile(name)
        return "applying " + name
    }
    function save(name: string): string {
        if (CameraService.controls.length === 0)
            return "the controls are not read yet: open the camera once"
        CameraService.saveProfile(name)
        return "saved " + name
    }
    function bubble(): string { return CameraBubble.openOn(Screens.focused()?.name ?? "") }
    // A still, a recording started or stopped: each after its delay, as the bubble's buttons.
    function photo(): void { CameraService.photo() }
    function record(): string {
        if (CameraService.recordingNow) {
            CameraService.stopRecording()
            return "stopping"
        }
        CameraService.startRecording()
        return "recording in " + CameraService.recordDelay + " s"
    }
    function profiles(): string { return CameraService.profiles.map(p => p.name + (p.atLogin ? " (at start)" : "")).join("\n") }
}
