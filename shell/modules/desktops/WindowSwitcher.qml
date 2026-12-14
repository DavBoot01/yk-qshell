pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland

import qs.themes
import qs.services

// WindowSwitcher — the windows of the desktop shown, on every monitor, as live pictures in a row: one is
// chosen and focused. Made for a desktop whose windows cover one another (monocle, fullscreen, maximized),
// where the next one cannot be reached by pointing at it.
//
//   WindowSwitcher.next() / prev()  — as ALT+TAB: opens with the window focused before this one chosen, then
//                                     each call chooses the next (previous); letting go of ALT or SUPER
//                                     focuses the chosen one
//   WindowSwitcher.toggle()         — opens and stays open: chosen with the arrows, TAB, a click or a hover
//   Enter or a click focuses the chosen window, Escape or a click outside closes.
//
// The most recently focused first. The windows are hyprland-vdm's (DesktopWindows, followed while open);
// the pictures the shell's own, taken only while open. Shown through a ScreenOverlay that makes the view
// as it opens and lets it go once closed.
Singleton {
    id: root

    // ── API ───────────────────────────────────────────────────────────────────
    readonly property bool opened: root._open
    // Whether its view is wanted (ScreenOverlay's `active`): from a moment before it opens.
    readonly property bool wanted: root._wanted || root._open
    readonly property var screen: root._screen

    function next(): void { root._step(1) }
    function prev(): void { root._step(-1) }
    function toggle(): void {
        if (root._open) {
            root.close()
            return
        }
        root._hold = false
        root._start(0)
    }
    function close(): void {
        root._wanted = false
        root._open = false
        root._hold = false
    }
    // Focuses the chosen window, and closes.
    function choose(): void {
        const w = root._windows[root._pick]
        root.close()
        if (w)
            DesktopWindows.focus(w.address)
    }

    // ── State ─────────────────────────────────────────────────────────────────
    property bool _open: false
    property bool _wanted: false
    property var _screen: null
    // Opened by next()/prev(): letting go of the modifier chooses.
    property bool _hold: false
    property int _pick: 0
    // Where the pick starts once the windows are known: 1, the window before this one, for next().
    property int _startPick: 0

    function _step(by: int): void {
        if (root._open || root._wanted) {
            root._move(by)
            return
        }
        root._hold = true
        root._start(by > 0 ? 1 : -1)
    }
    function _start(pick: int): void {
        if (!VirtualDesktops.available)
            return
        root._screen = Screens.focused()
        root._startPick = pick
        root._pick = 0
        root._settle()
        root._wanted = true
        Qt.callLater(() => { if (root._wanted) root._open = true })
    }
    function _move(by: int): void {
        const n = root._windows.length
        if (n > 0)
            root._pick = ((root._pick + by) % n + n) % n
    }
    // The pick where it starts, once the windows have come.
    function _settle(): void {
        const n = root._windows.length
        if (n === 0 || root._startPick === 0)
            return
        root._pick = ((root._startPick % n) + n) % n
        root._startPick = 0
    }
    on_WindowsChanged: {
        root._settle()
        if (root._pick >= root._windows.length)
            root._pick = Math.max(0, root._windows.length - 1)
    }

    Binding {
        target: DesktopWindows
        property: "wanted"
        value: true
        when: root._wanted || root._open
        restoreMode: Binding.RestoreBindingOrValue
    }

    // The windows of the desktop shown on every monitor of the group main, the most recently focused first;
    // scratchpads left out.
    readonly property var _windows: {
        const d = DesktopWindows.desktops.find(e => e.active)
        if (!d)
            return []
        const all = []
        for (const s of d.slots || [])
            for (const w of s.windows || [])
                all.push(Object.assign({ connector: s.connector }, w))
        return all.sort((a, b) => a.focus - b.focus)
    }

    // A window's proportions for its picture, bounded so that none is a sliver.
    function _aspect(w: var): real {
        return w.h > 0 ? Math.max(0.5, Math.min(2.4, w.w / w.h)) : 1.6
    }

    readonly property var _toplevels: {
        const byAddress = {}
        for (const t of ToplevelManager.toplevels.values) {
            const a = t.HyprlandToplevel?.address
            if (a)
                byAddress["0x" + a] = t
        }
        return byAddress
    }

    // ── What the overlay shows ────────────────────────────────────────────────
    property Component view: Component {
        Item {
            id: win

            // For its window: shown while open, and while the panel fades out; the keyboard while open.
            readonly property bool shown: root._open || panel.opacity > 0
            readonly property bool wantsKeyboard: root._open

            // A click outside the panel closes.
            MouseArea {
                anchors.fill: parent
                onClicked: root.close()
            }

            Item {
                anchors.fill: parent
                focus: root._open
                Keys.onPressed: event => {
                    const k = event.key
                    if (k === Qt.Key_Escape)
                        root.close()
                    else if (k === Qt.Key_Return || k === Qt.Key_Enter || k === Qt.Key_Space)
                        root.choose()
                    else if (k === Qt.Key_Tab || k === Qt.Key_Right || k === Qt.Key_Down)
                        root._move(1)
                    else if (k === Qt.Key_Backtab || k === Qt.Key_Left || k === Qt.Key_Up)
                        root._move(-1)
                    else
                        return
                    event.accepted = true
                }
                // Opened as ALT+TAB: the modifier let go is the choice.
                Keys.onReleased: event => {
                    if (!root._hold)
                        return
                    const k = event.key
                    if (k === Qt.Key_Alt || k === Qt.Key_Meta || k === Qt.Key_Super_L || k === Qt.Key_Super_R) {
                        event.accepted = true
                        root.choose()
                    }
                }
            }

            Rectangle {
                id: panel

                readonly property real pad: 18
                readonly property real gap: 14
                // Each picture as high as this, as wide as its window's proportions (bounded).
                readonly property real thumbHeight: Math.min(200, win.height * 0.2)
                // The row's width, every picture in one line: the panel wraps them past 90 % of the screen.
                readonly property real rowWidth: {
                    let total = 0
                    for (const w of root._windows)
                        total += panel.thumbHeight * root._aspect(w)
                    return total + Math.max(0, root._windows.length - 1) * panel.gap
                }

                anchors.centerIn: parent
                width:  Math.min(win.width * 0.9, Math.max(320, rowWidth) + 2 * pad)
                height: column.implicitHeight + 2 * pad
                radius: Theme.bubble.radius
                color: Theme.bubble.background
                border.width: 1
                border.color: Theme.colors.outline

                opacity: root._open ? 1 : 0
                scale:   root._open ? 1 : 0.97
                Behavior on opacity { NumberAnimation { duration: Theme.animation.duration } }
                Behavior on scale   { NumberAnimation { duration: Theme.animation.duration; easing.type: Easing.OutQuad } }

                // Clicks between the pictures stay on the panel.
                MouseArea { anchors.fill: parent }

                Column {
                    id: column
                    anchors.centerIn: parent
                    width: parent.width - 2 * panel.pad
                    spacing: 12

                    Text {
                        visible: root._windows.length === 0
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: Translation.tr("No windows on this desktop")
                        color: Theme.widget.textColorDim
                        font.family: Theme.widget.fontFamily
                        font.pixelSize: Theme.widget.fontSize
                    }

                    Flow {
                        id: flow
                        width: parent.width
                        spacing: panel.gap

                        Repeater {
                            model: root._windows

                            delegate: Column {
                                id: card

                                required property var modelData
                                required property int index
                                readonly property bool chosen: card.index === root._pick
                                readonly property real aspect: root._aspect(card.modelData)

                                spacing: 6
                                width: panel.thumbHeight * card.aspect

                                WindowThumb {
                                    width: parent.width
                                    height: panel.thumbHeight
                                    w: card.modelData
                                    toplevel: root._toplevels[card.modelData.address] ?? null
                                    capturing: root._open
                                    picked: card.chosen
                                    onActivated: {
                                        root._pick = card.index
                                        root.choose()
                                    }
                                }

                                Text {
                                    width: parent.width
                                    horizontalAlignment: Text.AlignHCenter
                                    elide: Text.ElideRight
                                    text: card.modelData.title || card.modelData.class || ""
                                    color: card.chosen ? Theme.widget.textColor : Theme.widget.textColorDim
                                    font.family: Theme.widget.fontFamily
                                    font.pixelSize: Theme.widget.fontSizeSmall
                                    font.bold: card.chosen
                                }

                                HoverHandler {
                                    onHoveredChanged: if (hovered && !root._hold) root._pick = card.index
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
