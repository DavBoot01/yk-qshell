pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland

import qs.services

// ScreenOverlay — a window over a whole monitor, for what a module draws over everything and is used in
// place: the desktops' overview, the screenshot's editor.
//
//   ScreenOverlay { name: "overview"; screen: Overview.screen; active: Overview.wanted; content: Overview.view }
//
// `content` is made when `active` turns true, filling the window, and let go once `active` is false and
// the content no longer `shown`, its closing fade over: what is not on the screen holds no memory. It
// shows while the content's `shown` is true, and has the keyboard to itself while its `wantsKeyboard` is.
// On `screen`, else on the focused monitor.
PanelWindow {
    id: win

    // Its name, in the blur namespace "myshell:<name>".
    required property string name
    property Component content

    screen: PanelManager.focusedScreen()

    // Whether the content is wanted: made as it turns true, let go once false and no longer shown.
    property bool active: true
    // Over the whole monitor, the bar too (the lock's preview); else beneath the bar.
    property bool fullScreen: false

    property Item item: null
    function _settle(): void {
        if (win.active && !win.item)
            win.item = win.content.createObject(holder)
        else if (!win.active && win.item && !win.item.shown) {
            const gone = win.item
            win.item = null
            gone.destroy()
        }
    }
    onActiveChanged: win._settle()
    Component.onCompleted: win._settle()
    Component.onDestruction: if (win.item) win.item.destroy()
    Connections {
        target: win.item
        function onShownChanged(): void { win._settle() }
    }

    WlrLayershell.namespace: "myshell:" + win.name
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: win.item?.wantsKeyboard ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    // -1: the other surfaces' zones are not kept clear of, the window reaches every edge.
    exclusiveZone: win.fullScreen ? -1 : 0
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
