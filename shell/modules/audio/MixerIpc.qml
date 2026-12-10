pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Io


// MixerIpc — the audio mixer in the middle of the screen, on the monitor Hyprland has focused:
//   qs ipc call mixer toggle | close
//   qs ipc call mixer open <playback|recording|outputs|inputs|cards>
IpcHandler {
    target: "mixer"
    function toggle(): void { Mixer.toggle(Mixer.focusedScreen()) }
    function open(view: string): void { Mixer.open(Mixer.focusedScreen(), view) }
    function close(): void { Mixer.close() }
}
