pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland

import qs.services

// ScreenOverlay — a window over a whole monitor, for what a module draws over everything and is used in
// place: the desktops' overview, the screenshot's editor.
//
//   ScreenOverlay { name: "overview"; screen: Overview.screen; content: Overview.view }
//
// `content` is made once, filling the window: it shows while the content's `shown` is true (its closing
// fade included), and has the keyboard to itself while its `wantsKeyboard` is. On `screen`, else on the
// focused monitor.
PanelWindow {
    id: win

    // Its name, in the blur namespace "myshell:<name>".
    required property string name
    property Component content

    screen: PanelManager.focusedScreen()

    property Item item: null
    Component.onCompleted: win.item = win.content.createObject(holder)
    Component.onDestruction: if (win.item) win.item.destroy()

    WlrLayershell.namespace: "myshell:" + win.name
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: win.item?.wantsKeyboard ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    exclusiveZone: 0
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    anchors { top: true; bottom: true; left: true; right: true }
    visible: win.item?.shown ?? false

    FocusScope {
        id: holder
        anchors.fill: parent
        focus: true
    }
    onItemChanged: if (win.item) win.item.anchors.fill = holder
}
