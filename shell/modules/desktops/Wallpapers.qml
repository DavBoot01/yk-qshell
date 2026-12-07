pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland

import qs.themes
import qs.services

// Wallpapers — the wallpaper of the desktop each monitor shows (hyprland-vdm 0.9), drawn by the shell.
//
// hyprland-vdm says which image each desktop has (vdm.desktop{ wallpaper } or vdm.desktops{ wallpaper })
// and does not draw it: VirtualDesktops.slots[].wallpaper is the image of the desktop a monitor shows.
// Each monitor gets a window on the background layer, under every other window, with that image filling it;
// a change of desktop fades from one image to the next.
//
// A monitor whose desktop has no wallpaper, one hyprland-vdm does not manage, or a hyprland-vdm before 0.9,
// gets no window: what is under it shows, the wallpaper of another program such as hyprpaper. Where the
// desktops declare wallpapers, that program is not needed.
//
// A singleton, so that shell.qml makes its windows at startup (initialize()). A screen is matched to its
// slot by its name, which is the connector.
Singleton {
    id: root

    // ── Settings ──────────────────────────────────────────────────────────────
    property bool enabled: true
    property int  fadeDuration: 400

    // ── API ───────────────────────────────────────────────────────────────────
    function initialize(): void {}

    // A path as hyprland-vdm gives it, as a URL; "~" is the home directory.
    function _url(path: string): string {
        if (path === "")
            return ""
        const home = Quickshell.env("HOME") ?? ""
        const p = path === "~" ? home : path.startsWith("~/") ? home + path.slice(1) : path
        return "file://" + p
    }

    // ── One window per screen ─────────────────────────────────────────────────
    Variants {
        model: Quickshell.screens

        PanelWindow {
            id: win

            required property var modelData
            screen: modelData

            readonly property var slot: VirtualDesktops.slots.find(s => s.connector === win.modelData.name) ?? null
            readonly property string source: root.enabled && win.slot && win.slot.wallpaper
                ? root._url(win.slot.wallpaper) : ""

            WlrLayershell.namespace: "myshell:wallpaper"
            WlrLayershell.layer: WlrLayer.Background
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
            exclusiveZone: 0
            exclusionMode: ExclusionMode.Ignore
            anchors { top: true; bottom: true; left: true; right: true }
            color: "black"
            mask: Region {}
            visible: win.source !== ""

            // Two images: the one shown, and the next, which fades in over it once loaded.
            property int _front: 0
            onSourceChanged: {
                if (win.source === "")
                    return
                const back = win._front === 0 ? second : first
                if (back.source.toString() === win.source && back.status === Image.Ready) {
                    win._front = win._front === 0 ? 1 : 0
                    return
                }
                back.source = win.source
            }
            Component.onCompleted: {
                first.source = win.source
            }

            component Layer: Image {
                required property int index
                anchors.fill: parent
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                cache: true
                smooth: true
                sourceSize.width: win.width
                sourceSize.height: win.height
                opacity: win._front === index && status === Image.Ready ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: root.fadeDuration } }
                onStatusChanged: {
                    if (status === Image.Ready && source.toString() === win.source)
                        win._front = index
                    else if (status === Image.Error)
                        console.warn("wallpaper: cannot read " + source)
                }
            }

            Layer { id: first;  index: 0 }
            Layer { id: second; index: 1; z: win._front === 1 ? 1 : 0 }
        }
    }
}
