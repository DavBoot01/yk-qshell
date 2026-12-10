pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Io

import qs.services

// BrightnessIpc — the screen's light, for the keys (Hyprland: bindel = , XF86MonBrightnessUp, exec, …):
//   qs ipc call brightness up | down          one step
//   qs ipc call brightness set <0-100> | get
//   qs ipc call brightness keyboardUp | keyboardDown
IpcHandler {
    target: "brightness"
    function up(): void { Brightness.step(1); Brightness.announced() }
    function down(): void { Brightness.step(-1); Brightness.announced() }
    function set(percent: int): void { Brightness.set(percent); Brightness.announced() }
    function get(): int { return Brightness.percent }
    function keyboardUp(): void { if (Brightness.keyboard) Brightness.stepLight(Brightness.keyboard.id, 1) }
    function keyboardDown(): void { if (Brightness.keyboard) Brightness.stepLight(Brightness.keyboard.id, -1) }
}
