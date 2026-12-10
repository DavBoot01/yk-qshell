pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Io

import qs.services

// MediaIpc — the player at hand, for the keys (Hyprland, hyprland.lua):
//   hl.bind("XF86AudioPlay", hl.dsp.exec_cmd("qs ipc -p <shell> call media playPause"))
//   qs ipc call media playPause | next | previous | stop | bubble | status
// A key's change shows the player for a moment.
IpcHandler {
    target: "media"
    function playPause(): void { MediaService.playPause(""); MediaService.announced("play-pause") }
    function next(): void { MediaService.next(""); MediaService.announced("next") }
    function previous(): void { MediaService.previous(""); MediaService.announced("previous") }
    function stop(): void { MediaService.stop("") }
    function bubble(): string { return MediaBubble.openOn(Screens.focused()?.name ?? "") }
    function status(): string {
        const p = MediaService.player
        return p ? p.identity + " · " + p.status + " · " + MediaService.title + " · " + MediaService.artist : "no player"
    }
}
