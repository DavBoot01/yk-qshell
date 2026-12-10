pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland

import qs.themes
import qs.services

// PopupStack — the window of what pops up over the screen as it happens, on the focused monitor, at an edge:
// notifications, toasts, files over Bluetooth. A module's stack (an Item) is its content:
//
//   PopupStack { name: "toasts"; vertical: "top"; horizontal: "center"; Toasts {} }
//
// The window is as large as the content (its implicit size), shown while the content's `shown` is true,
// and takes the keyboard on demand while its `wantsKeyboard` is (a reply typed in a notification). Below the
// bar at the top, `margin` from the other edges.
PanelWindow {
    id: win

    // Its name, in the blur namespace "myshell:<name>".
    required property string name
    // "top" | "bottom"; "left" | "center" | "right".
    property string vertical:   "top"
    property string horizontal: "right"
    property real   margin:     12

    // The stack: shown while its `shown`, sized by its implicit size.
    default property Item content

    screen: PanelManager.focusedScreen()

    WlrLayershell.namespace: "myshell:" + win.name
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: win.content?.wantsKeyboard ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    exclusiveZone: 0
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"

    anchors {
        top:    win.vertical === "top"
        bottom: win.vertical === "bottom"
        left:   win.horizontal === "left"
        right:  win.horizontal === "right"
    }
    margins {
        top:    win.vertical === "top" ? Theme.sizes.barHeight + win.margin : 0
        bottom: win.vertical === "bottom" ? win.margin : 0
        left:   win.horizontal === "left" ? win.margin : 0
        right:  win.horizontal === "right" ? win.margin : 0
    }
    implicitWidth:  Math.max(1, win.content?.implicitWidth ?? 0)
    implicitHeight: Math.max(1, win.content?.implicitHeight ?? 0)
    visible: win.content?.shown ?? false

    Item {
        id: holder
        anchors.fill: parent
    }
    onContentChanged: {
        if (!win.content)
            return
        win.content.parent = holder
        win.content.anchors.fill = holder
    }
}
