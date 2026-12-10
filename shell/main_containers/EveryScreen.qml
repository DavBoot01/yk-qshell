pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland

// EveryScreen — a window on every monitor, taking no input and reserving no room, for what a module draws
// on each: the wallpaper, behind everything; the desktops' card, over everything, clicks going through.
//
//   EveryScreen { name: "wallpaper"; layer: WlrLayer.Background; content: Wallpapers.view }
//
// `content` is made once per screen, given it (`screen`). The window shows while the content's `shown` is
// true; it covers the screen (`fill`), or is as large as the content and the compositor centres it.
Scope {
    id: root

    // Its name, in the blur namespace "myshell:<name>".
    required property string name
    property int  layer: WlrLayer.Overlay
    property bool fill:  true
    // Made for each screen: `required property var screen`, `shown`, and its implicit size when not `fill`.
    property Component content

    Variants {
        model: Quickshell.screens

        PanelWindow {
            id: win

            required property var modelData
            screen: modelData

            property Item item: null
            Component.onCompleted: win.item = root.content.createObject(holder, { "screen": win.modelData })
            Component.onDestruction: if (win.item) win.item.destroy()

            WlrLayershell.namespace: "myshell:" + root.name
            WlrLayershell.layer: root.layer
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
            exclusiveZone: 0
            exclusionMode: ExclusionMode.Ignore
            color: "transparent"
            mask: Region {}

            anchors {
                top:    root.fill
                bottom: root.fill
                left:   root.fill
                right:  root.fill
            }
            implicitWidth:  root.fill ? 0 : Math.max(1, win.item?.implicitWidth ?? 0)
            implicitHeight: root.fill ? 0 : Math.max(1, win.item?.implicitHeight ?? 0)
            visible: win.item?.shown ?? false

            Item {
                id: holder
                anchors.fill: parent
            }
            onItemChanged: if (win.item) win.item.anchors.fill = holder
        }
    }
}
