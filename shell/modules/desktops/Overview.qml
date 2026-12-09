pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland

import qs.themes
import qs.services

// Overview — the desktops of hyprland-vdm as miniatures, in a panel in the middle of the focused monitor.
//
//   Overview.open() / close() / toggle()
//
// One card per desktop. In each, the desktop's slots are where their monitors are in the layout, at scale,
// and the windows on them where they are, each a live picture of the window (ScreencopyView, the toplevel
// matched by the address DesktopWindows gives), or its class where there is no picture. A window hyprland-vdm
// moved away from a monitor that went away carries a badge with that monitor's name: it goes back there
// when the monitor returns (hyprland-vdm 0.6). A sticky window, on every desktop of its monitor, carries a
// pin (hyprland-vdm 0.11). Under the miniature, a desktop's scratchpads that hold windows, with the windows
// in them; the desktop shown has every scratchpad declared there, empty ones too (hyprland-vdm 0.10).
//
// ── Interactions ──────────────────────────────────────────────────────────────
//   Click on a desktop          → switch to it, close
//   Click on a window           → focus it (its desktop shows), close
//   Drag a window onto a slot   → move it there, on that card's desktop; a floating window lands where it
//                                 was dropped, a tiled one where the layout puts it. The panel stays open.
//   Drag a window onto a scratchpad of the desktop shown → put it into that scratchpad
//   Drag a scratchpad's window onto a slot → take it out, onto that desktop and slot, where it is dropped
//   Click on a scratchpad of the desktop shown → summon or dismiss it, close
//   Right click on a window     → a menu: sticky or not, into a scratchpad of the desktop shown
//   Typing                      → search the windows by title and class: those that do not match fade, the
//                                 one picked is ringed; Tab / ↓ / → the next, Shift+Tab / ↑ / ← the one
//                                 before, Enter focuses it and closes; Backspace takes a letter back
//   Esc, or a click outside     → close (a menu first, then the search)
//
// The windows record flows only while the panel is open (DesktopWindows.wanted). The delegates are nested
// rather than inline components, which would not see this document's ids.
Singleton {
    id: root

    // ── API ───────────────────────────────────────────────────────────────────
    readonly property bool opened: root._open

    function open(): void {
        if (!VirtualDesktops.available)
            return
        root._screen = Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]
        root._open = true
    }
    function close(): void {
        root._query = ""
        root._pick = 0
        root._dragging = null
        root._menu = null
        root._open = false
    }
    function toggle(): void { root._open ? root.close() : root.open() }

    // ── Search ────────────────────────────────────────────────────────────────
    property string _query: ""
    property int _pick: 0
    readonly property var _words: _query.toLowerCase().split(/\s+/).filter(w => w)
    function _matches(w: var): bool {
        if (_words.length === 0)
            return true
        const text = ((w.title || "") + " " + (w.class || "")).toLowerCase()
        return _words.every(x => text.includes(x))
    }
    // Every window that matches, on a slot or in a scratchpad, the most recently focused first.
    readonly property var _found: {
        if (_words.length === 0)
            return []
        const out = []
        for (const d of DesktopWindows.desktops) {
            for (const sl of d.slots || [])
                for (const w of sl.windows || [])
                    if (_matches(w)) out.push(w)
            for (const p of d.scratchpads || [])
                for (const w of p.windows || [])
                    if (_matches(w)) out.push(w)
        }
        return out.sort((a, b) => (b.focus ?? 0) - (a.focus ?? 0))
    }
    readonly property string _picked: _found.length > 0 ? _found[Math.min(_pick, _found.length - 1)].address : ""
    on_QueryChanged: _pick = 0

    function _key(event: var): bool {
        const k = event.key
        if (k === Qt.Key_Backspace) {
            if (_query === "")
                return false
            _query = _query.slice(0, -1)
        } else if ((k === Qt.Key_Tab || k === Qt.Key_Down || k === Qt.Key_Right) && _found.length > 0) {
            _pick = (_pick + 1) % _found.length
        } else if ((k === Qt.Key_Backtab || k === Qt.Key_Up || k === Qt.Key_Left) && _found.length > 0) {
            _pick = (_pick - 1 + _found.length) % _found.length
        } else if ((k === Qt.Key_Return || k === Qt.Key_Enter) && _picked !== "") {
            DesktopWindows.focus(_picked)
            close()
        } else if (event.text !== "" && event.text.charCodeAt(0) >= 32 && !(event.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier))) {
            _query += event.text
        } else {
            return false
        }
        return true
    }

    // ── State ─────────────────────────────────────────────────────────────────
    property bool _open: false
    property var _screen: null

    Binding {
        target: DesktopWindows
        property: "wanted"
        value: root._open
    }
    Binding {
        target: DesktopWindows
        property: "hold"
        value: root._dragging !== null
    }

    // The toplevels by address ("0x…"), for the pictures.
    readonly property var _toplevels: {
        const byAddress = {}
        for (const t of ToplevelManager.toplevels.values) {
            const a = t.HyprlandToplevel?.address
            if (a)
                byAddress["0x" + a] = t
        }
        return byAddress
    }

    // The window being dragged: { address, desktop, slot, floating, w, h, scratchpad } (size in the
    // miniature; scratchpad: the one it is in, or ""), or null.
    property var _dragging: null

    // The window whose menu is open: { address, sticky, x, y } (where, in the panel window), or null.
    property var _menu: null

    PanelWindow {
        id: win

        screen: root._screen
        visible: root._open || panel.opacity > 0

        WlrLayershell.namespace: "myshell:overview"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: root._open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
        exclusiveZone: 0
        exclusionMode: ExclusionMode.Ignore
        color: "transparent"
        anchors { top: true; bottom: true; left: true; right: true }

        // ── Dim; a click outside the panel closes ─────────────────────────────
        Rectangle {
            anchors.fill: parent
            color: "#000000"
            opacity: root._open ? 0.35 : 0
            Behavior on opacity { NumberAnimation { duration: Theme.animation.duration } }

            MouseArea {
                anchors.fill: parent
                onClicked: root.close()
            }
        }

        Item {
            anchors.fill: parent
            focus: root._open
            Keys.onEscapePressed: {
                if (root._menu !== null)
                    root._menu = null
                else if (root._query !== "")
                    root._query = ""
                else
                    root.close()
            }
            Keys.onPressed: event => { if (root._key(event)) event.accepted = true }
        }

        // ── The panel ─────────────────────────────────────────────────────────
        Rectangle {
            id: panel

            readonly property real pad: 20
            readonly property real gap: 16
            readonly property int count: Math.max(1, DesktopWindows.desktops.length)
            // Cards side by side where they fit, in rows where they do not.
            readonly property real maxWidth: win.width * 0.9
            readonly property real cardWidth: Math.max(260, Math.min(680,
                (maxWidth - 2 * pad - (count - 1) * gap) / count))
            readonly property int perRow: Math.max(1, Math.floor((maxWidth - 2 * pad + gap) / (cardWidth + gap)))

            anchors.centerIn: parent
            width:  Math.min(count, perRow) * (cardWidth + gap) - gap + 2 * pad
            height: body.implicitHeight + 2 * pad
            radius: Theme.bubble.radius
            color: Theme.bubble.background
            border.width: 1
            border.color: Theme.colors.outline

            opacity: root._open ? 1 : 0
            scale:   root._open ? 1 : 0.96
            Behavior on opacity { NumberAnimation { duration: Theme.animation.duration } }
            Behavior on scale   { NumberAnimation { duration: Theme.animation.duration; easing.type: Easing.OutQuad } }

            // Clicks between the cards stay on the panel.
            MouseArea { anchors.fill: parent }

            Column {
                id: body
                anchors { left: parent.left; right: parent.right; top: parent.top; margins: panel.pad }
                spacing: 12

                // The search, while something is typed.
                Text {
                    visible: root._query !== ""
                    text: "󰍉  " + root._query
                          + "   ·   " + (root._found.length === 0 ? Translation.tr("no window matches")
                              : (Math.min(root._pick, root._found.length - 1) + 1) + " / " + root._found.length
                                + "  ·  " + (root._found[Math.min(root._pick, root._found.length - 1)].title || ""))
                    width: parent.width
                    elide: Text.ElideRight
                    color: root._found.length === 0 ? Theme.widget.textColorDim : Theme.widget.textColor
                    font.family: Theme.widget.fontFamily
                    font.pixelSize: Theme.widget.fontSize
                }
                Text {
                    visible: root._query === "" && DesktopWindows.available
                    text: Translation.tr("Type to search the windows")
                    color: Theme.widget.textColorDim
                    font.family: Theme.widget.fontFamily
                    font.pixelSize: Theme.widget.fontSizeSmall
                }

                Text {
                    visible: !DesktopWindows.available
                    text: DesktopWindows.reason !== "" ? DesktopWindows.reason : Translation.tr("Waiting for the desktops…")
                    color: Theme.widget.textColorDim
                    font.family: Theme.widget.fontFamily
                    font.pixelSize: Theme.widget.fontSize
                }

                Flow {
                    width: parent.width
                    spacing: panel.gap

                    // ── One desktop ───────────────────────────────────────────
                    Repeater {
                        model: DesktopWindows.desktops

                        delegate: Rectangle {
                            id: card

                            required property var modelData
                            readonly property var desktop: modelData

                            // The box of the desktop's slots in the layout, and the scale that fits it.
                            readonly property var box: {
                                const s = card.desktop.slots || []
                                if (s.length === 0)
                                    return { x: 0, y: 0, w: 1, h: 1 }
                                const x0 = Math.min(...s.map(v => v.geometry.x))
                                const y0 = Math.min(...s.map(v => v.geometry.y))
                                const x1 = Math.max(...s.map(v => v.geometry.x + v.geometry.w))
                                const y1 = Math.max(...s.map(v => v.geometry.y + v.geometry.h))
                                return { x: x0, y: y0, w: Math.max(1, x1 - x0), h: Math.max(1, y1 - y0) }
                            }
                            readonly property real k: (card.width - 16) / card.box.w

                            width: panel.cardWidth
                            height: header.height + miniature.height + 24
                                + (pads.visible ? pads.height + 8 : 0)
                            radius: Theme.rounding.card
                            color: cardMouse.containsMouse ? Theme.widget.hoverBackground : Theme.widget.subtleBackground
                            border.width: card.desktop.active ? 2 : 1
                            border.color: card.desktop.active ? Theme.colors.primary : Theme.colors.outline

                            MouseArea {
                                id: cardMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    VirtualDesktops.switchTo(card.desktop.index)
                                    root.close()
                                }
                            }

                            Row {
                                id: header
                                x: 8
                                y: 8
                                spacing: 8

                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: card.desktop.index
                                    color: card.desktop.active ? Theme.colors.primary : Theme.widget.textColor
                                    font.family: Theme.widget.fontFamily
                                    font.pixelSize: Theme.widget.fontSizeLarge
                                    font.bold: true
                                }
                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: card.desktop.name || (Translation.tr("Desktop") + " " + card.desktop.index)
                                    color: Theme.widget.textColor
                                    font.family: Theme.widget.fontFamily
                                    font.pixelSize: Theme.widget.fontSize
                                }
                            }

                            Item {
                                id: miniature
                                x: 8
                                anchors { top: header.bottom; topMargin: 8 }
                                width: card.width - 16
                                height: card.box.h * card.k

                                // ── One slot: its monitor, at scale ───────────
                                Repeater {
                                    model: card.desktop.slots

                                    delegate: Rectangle {
                                        id: slotView

                                        required property var modelData
                                        readonly property var slot: modelData

                                        x: (slot.geometry.x - card.box.x) * card.k
                                        y: (slot.geometry.y - card.box.y) * card.k
                                        width:  slot.geometry.w * card.k
                                        height: slot.geometry.h * card.k
                                        color: drop.containsDrag ? Theme.widget.activeBackground : Qt.rgba(0, 0, 0, 0.25)
                                        border.width: drop.containsDrag ? 2 : 1
                                        border.color: drop.containsDrag ? Theme.colors.primary : Theme.colors.outline
                                        clip: true

                                        Text {
                                            anchors { right: parent.right; bottom: parent.bottom; margins: 3 }
                                            text: slotView.slot.connector
                                            color: Theme.widget.textColorDim
                                            opacity: 0.7
                                            font.family: Theme.widget.fontFamily
                                            font.pixelSize: 9
                                        }

                                        DropArea {
                                            id: drop
                                            anchors.fill: parent
                                            keys: ["vdm-window"]
                                            onDropped: d => {
                                                const w = root._dragging
                                                if (!w)
                                                    return
                                                // The window's top left corner, in the output's logical pixels.
                                                const x = Math.max(0, (d.x - ghost.Drag.hotSpot.x) / card.k)
                                                const y = Math.max(0, (d.y - ghost.Drag.hotSpot.y) / card.k)
                                                const desktop = slotView.slot.static ? 1 : card.desktop.index
                                                if (w.desktop === desktop && w.slot === slotView.slot.slot && !w.floating)
                                                    return
                                                DesktopWindows.move(w.address, desktop, slotView.slot.slot,
                                                                    w.floating ? x : -1, w.floating ? y : -1)
                                                d.accept()
                                            }
                                        }

                                        // ── One window: its picture, or its class ──
                                        Repeater {
                                            // The most recently focused drawn last, on top.
                                            model: (slotView.slot.windows || []).slice().sort((a, b) => b.focus - a.focus)

                                            delegate: Rectangle {
                                                id: wv

                                                required property var modelData
                                                readonly property var w: modelData
                                                readonly property var toplevel: root._toplevels[w.address] ?? null
                                                readonly property bool dragged: root._dragging !== null
                                                    && root._dragging.address === w.address

                                                x: w.x * card.k
                                                y: w.y * card.k
                                                width:  Math.max(6, w.w * card.k)
                                                height: Math.max(6, w.h * card.k)
                                                radius: 2
                                                color: Theme.colors.surface
                                                readonly property bool picked: root._picked === w.address
                                                border.width: wMouse.containsMouse || wv.picked ? 2 : 1
                                                border.color: wMouse.containsMouse || wv.picked ? Theme.colors.primary : Theme.colors.outline
                                                opacity: wv.dragged ? 0.35 : root._matches(w) ? 1 : 0.18
                                                z: wv.picked ? 10 : 0

                                                ScreencopyView {
                                                    id: picture
                                                    anchors { fill: parent; margins: 1 }
                                                    captureSource: root._open ? wv.toplevel : null
                                                    live: true
                                                    visible: picture.hasContent
                                                }

                                                Text {
                                                    anchors.centerIn: parent
                                                    width: parent.width - 4
                                                    visible: !picture.hasContent
                                                    text: wv.w.class || "?"
                                                    horizontalAlignment: Text.AlignHCenter
                                                    elide: Text.ElideRight
                                                    color: Theme.widget.textColorDim
                                                    font.family: Theme.widget.fontFamily
                                                    font.pixelSize: 9
                                                }

                                                // ── The monitor it goes back to ──
                                                Rectangle {
                                                    visible: !!wv.w.home && wv.width > 24 && wv.height > 16
                                                    anchors { left: parent.left; top: parent.top; margins: 2 }
                                                    width: Math.min(homeLabel.implicitWidth + 6, wv.width - 4)
                                                    height: homeLabel.implicitHeight + 2
                                                    radius: 2
                                                    color: Theme.colors.primary
                                                    opacity: 0.9

                                                    Text {
                                                        id: homeLabel
                                                        anchors { fill: parent; leftMargin: 3; rightMargin: 3 }
                                                        verticalAlignment: Text.AlignVCenter
                                                        text: "↩ " + (wv.w.home ?? "")
                                                        elide: Text.ElideRight
                                                        color: Theme.colors.surface
                                                        font.family: Theme.widget.fontFamily
                                                        font.pixelSize: 9
                                                    }
                                                }

                                                // ── On every desktop of its monitor ──
                                                Rectangle {
                                                    visible: wv.w.sticky === true && wv.width > 16 && wv.height > 16
                                                    anchors { right: parent.right; top: parent.top; margins: 2 }
                                                    width: pinLabel.implicitWidth + 6
                                                    height: pinLabel.implicitHeight + 2
                                                    radius: 2
                                                    color: Theme.colors.primary
                                                    opacity: 0.9

                                                    Text {
                                                        id: pinLabel
                                                        anchors.centerIn: parent
                                                        text: "󰐃"
                                                        color: Theme.colors.surface
                                                        font.family: Theme.widget.fontFamily
                                                        font.pixelSize: 10
                                                    }
                                                }

                                                MouseArea {
                                                    id: wMouse
                                                    anchors.fill: parent
                                                    hoverEnabled: true
                                                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                                                    cursorShape: wv.dragged ? Qt.ClosedHandCursor : Qt.PointingHandCursor
                                                    drag.target: ghost
                                                    drag.threshold: 6

                                                    property bool moved: false

                                                    onPressed: m => {
                                                        wMouse.moved = false
                                                        if (m.button === Qt.RightButton) {
                                                            wMouse.drag.target = null
                                                            return
                                                        }
                                                        wMouse.drag.target = ghost
                                                        const p = wv.mapToItem(ghost.parent, 0, 0)
                                                        ghost.x = p.x
                                                        ghost.y = p.y
                                                        ghost.Drag.hotSpot.x = m.x
                                                        ghost.Drag.hotSpot.y = m.y
                                                    }
                                                    onPositionChanged: {
                                                        if (wMouse.drag.active && !wMouse.moved) {
                                                            wMouse.moved = true
                                                            root._dragging = {
                                                                address: wv.w.address, desktop: card.desktop.index,
                                                                slot: slotView.slot.slot, floating: wv.w.floating === true,
                                                                w: wv.width, h: wv.height, scratchpad: ""
                                                            }
                                                        }
                                                    }
                                                    onReleased: {
                                                        if (wMouse.moved)
                                                            ghost.Drag.drop()
                                                        root._dragging = null
                                                    }
                                                    onClicked: m => {
                                                        if (wMouse.moved)
                                                            return
                                                        if (m.button === Qt.RightButton) {
                                                            const p = wv.mapToItem(menu.parent, m.x, m.y)
                                                            root._menu = { address: wv.w.address, sticky: wv.w.sticky === true,
                                                                           x: p.x, y: p.y }
                                                            return
                                                        }
                                                        DesktopWindows.focus(wv.w.address)
                                                        root.close()
                                                    }
                                                }
                                            }
                                        }
                                    }
                                }
                            }

                            // ── Its scratchpads ───────────────────────────────
                            Flow {
                                id: pads
                                x: 8
                                anchors { top: miniature.bottom; topMargin: 8 }
                                width: card.width - 16
                                spacing: 6

                                // Those holding windows; on the desktop shown, every one declared.
                                readonly property var tiles: {
                                    const held = card.desktop.scratchpads || []
                                    const names = card.desktop.active
                                        ? VirtualDesktops.scratchpads.map(p => p.name)
                                        : held.map(p => p.name)
                                    return names.map(n => {
                                        const h = held.find(p => p.name === n)
                                        return { name: n, open: h ? h.open : null, windows: h ? h.windows : [] }
                                    })
                                }
                                visible: pads.tiles.length > 0

                                Repeater {
                                    model: pads.tiles

                                    delegate: Rectangle {
                                        id: tile

                                        required property var modelData
                                        readonly property var pad: modelData
                                        readonly property bool here: card.desktop.active

                                        width: padRow.implicitWidth + 12
                                        height: 40
                                        radius: Theme.rounding.button
                                        color: padDrop.containsDrag ? Theme.widget.activeBackground
                                             : tileMouse.containsMouse && tile.here ? Theme.widget.hoverBackground
                                             : Qt.rgba(0, 0, 0, 0.25)
                                        border.width: padDrop.containsDrag || tile.pad.open ? 2 : 1
                                        border.color: padDrop.containsDrag || tile.pad.open ? Theme.colors.primary : Theme.colors.outline

                                        MouseArea {
                                            id: tileMouse
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            enabled: tile.here
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: {
                                                VirtualDesktops.toggleScratchpad(tile.pad.name)
                                                root.close()
                                            }
                                        }

                                        DropArea {
                                            id: padDrop
                                            anchors.fill: parent
                                            enabled: tile.here
                                            keys: ["vdm-window"]
                                            onDropped: d => {
                                                const w = root._dragging
                                                if (!w || w.scratchpad === tile.pad.name)
                                                    return
                                                VirtualDesktops.moveToScratchpad(tile.pad.name, w.address)
                                                d.accept()
                                            }
                                        }

                                        Row {
                                            id: padRow
                                            anchors.centerIn: parent
                                            spacing: 6

                                            Text {
                                                anchors.verticalCenter: parent.verticalCenter
                                                text: tile.pad.name
                                                color: tile.pad.open ? Theme.colors.primary : Theme.widget.textColor
                                                font.family: Theme.widget.fontFamily
                                                font.pixelSize: Theme.widget.fontSizeSmall
                                                font.bold: tile.pad.open !== null
                                            }

                                            // ── One of its windows ────────────────
                                            Repeater {
                                                model: tile.pad.windows

                                                delegate: Rectangle {
                                                    id: pv

                                                    required property var modelData
                                                    readonly property var w: modelData
                                                    readonly property var toplevel: root._toplevels[w.address] ?? null
                                                    readonly property bool dragged: root._dragging !== null
                                                        && root._dragging.address === w.address

                                                    height: 28
                                                    width: Math.max(16, Math.min(64, 28 * (w.w || 1) / Math.max(1, w.h || 1)))
                                                    radius: 2
                                                    color: Theme.colors.surface
                                                    readonly property bool picked: root._picked === w.address
                                                    border.width: pvMouse.containsMouse || pv.picked ? 2 : 1
                                                    border.color: pvMouse.containsMouse || pv.picked ? Theme.colors.primary : Theme.colors.outline
                                                    opacity: pv.dragged ? 0.35 : root._matches(w) ? 1 : 0.18

                                                    ScreencopyView {
                                                        id: pvPicture
                                                        anchors { fill: parent; margins: 1 }
                                                        captureSource: root._open ? pv.toplevel : null
                                                        live: true
                                                        visible: pvPicture.hasContent
                                                    }

                                                    Text {
                                                        anchors.centerIn: parent
                                                        width: parent.width - 2
                                                        visible: !pvPicture.hasContent
                                                        text: pv.w.class || "?"
                                                        horizontalAlignment: Text.AlignHCenter
                                                        elide: Text.ElideRight
                                                        color: Theme.widget.textColorDim
                                                        font.family: Theme.widget.fontFamily
                                                        font.pixelSize: 8
                                                    }

                                                    MouseArea {
                                                        id: pvMouse
                                                        anchors.fill: parent
                                                        hoverEnabled: true
                                                        cursorShape: pv.dragged ? Qt.ClosedHandCursor : Qt.PointingHandCursor
                                                        drag.target: ghost
                                                        drag.threshold: 6

                                                        property bool moved: false

                                                        onPressed: m => {
                                                            pvMouse.moved = false
                                                            const p = pv.mapToItem(ghost.parent, 0, 0)
                                                            ghost.x = p.x
                                                            ghost.y = p.y
                                                            ghost.Drag.hotSpot.x = m.x
                                                            ghost.Drag.hotSpot.y = m.y
                                                        }
                                                        onPositionChanged: {
                                                            if (pvMouse.drag.active && !pvMouse.moved) {
                                                                pvMouse.moved = true
                                                                // Its size on the miniature of the monitor, as a window's.
                                                                root._dragging = {
                                                                    address: pv.w.address, desktop: card.desktop.index, slot: -1,
                                                                    floating: true, w: Math.max(6, pv.w.w * card.k),
                                                                    h: Math.max(6, pv.w.h * card.k), scratchpad: tile.pad.name
                                                                }
                                                            }
                                                        }
                                                        onReleased: {
                                                            if (pvMouse.moved)
                                                                ghost.Drag.drop()
                                                            root._dragging = null
                                                        }
                                                        onClicked: {
                                                            if (pvMouse.moved)
                                                                return
                                                            DesktopWindows.focus(pv.w.address)
                                                            root.close()
                                                        }
                                                    }
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }

        // ── A window's menu ───────────────────────────────────────────────────
        MouseArea {
            anchors.fill: parent
            z: 90
            visible: root._menu !== null
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            onClicked: root._menu = null
        }

        Rectangle {
            id: menu

            readonly property var entries: {
                const m = root._menu
                if (!m)
                    return []
                const e = [{ text: Translation.tr(m.sticky ? "Only on its desktop" : "On every desktop"),
                             act: () => VirtualDesktops.setSticky(m.address, !m.sticky) }]
                for (const p of VirtualDesktops.scratchpads)
                    e.push({ text: Translation.tr("Into the scratchpad") + " " + p.name,
                             act: () => VirtualDesktops.moveToScratchpad(p.name, m.address) })
                return e
            }

            visible: root._menu !== null
            z: 91
            x: root._menu ? Math.min(root._menu.x, win.width - width - 8) : 0
            y: root._menu ? Math.min(root._menu.y, win.height - height - 8) : 0
            width: Math.max(180, menuColumn.implicitWidth + 12)
            height: menuColumn.implicitHeight + 12
            radius: Theme.rounding.card
            color: Theme.bubble.background
            border.width: 1
            border.color: Theme.colors.outline

            Column {
                id: menuColumn
                x: 6
                y: 6
                width: menu.width - 12

                Repeater {
                    model: menu.entries

                    delegate: Rectangle {
                        id: entry

                        required property var modelData

                        width: menuColumn.width
                        implicitWidth: entryLabel.implicitWidth + 16
                        height: 28
                        radius: Theme.rounding.button
                        color: entryMouse.containsMouse ? Theme.widget.hoverBackground : "transparent"

                        Text {
                            id: entryLabel
                            anchors { fill: parent; leftMargin: 8; rightMargin: 8 }
                            verticalAlignment: Text.AlignVCenter
                            text: entry.modelData.text
                            color: Theme.widget.textColor
                            font.family: Theme.widget.fontFamily
                            font.pixelSize: Theme.widget.fontSizeSmall
                        }

                        MouseArea {
                            id: entryMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                entry.modelData.act()
                                root._menu = null
                            }
                        }
                    }
                }
            }
        }

        // ── What follows the pointer while a window is dragged ────────────────
        Rectangle {
            id: ghost

            visible: root._dragging !== null
            width:  root._dragging ? root._dragging.w : 0
            height: root._dragging ? root._dragging.h : 0
            z: 100
            radius: 3
            color: Theme.colors.surface
            border.width: 2
            border.color: Theme.colors.primary
            opacity: 0.85

            Drag.active: root._dragging !== null
            Drag.keys: ["vdm-window"]

            ScreencopyView {
                anchors { fill: parent; margins: 2 }
                captureSource: root._dragging ? (root._toplevels[root._dragging.address] ?? null) : null
                live: true
            }
        }
    }
}
