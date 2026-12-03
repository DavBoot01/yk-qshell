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
// when the monitor returns (hyprland-vdm 0.6).
//
// ── Interactions ──────────────────────────────────────────────────────────────
//   Click on a desktop          → switch to it, close
//   Click on a window           → focus it (its desktop shows), close
//   Drag a window onto a slot   → move it there, on that card's desktop; a floating window lands where it
//                                 was dropped, a tiled one where the layout puts it. The panel stays open.
//   Esc, or a click outside     → close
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
        root._dragging = null
        root._open = false
    }
    function toggle(): void { root._open ? root.close() : root.open() }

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

    // The window being dragged: { address, desktop, slot, floating, w, h } (size in the miniature), or null.
    property var _dragging: null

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
            Keys.onEscapePressed: root.close()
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
                                                border.width: wMouse.containsMouse ? 2 : 1
                                                border.color: wMouse.containsMouse ? Theme.colors.primary : Theme.colors.outline
                                                opacity: wv.dragged ? 0.35 : 1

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

                                                MouseArea {
                                                    id: wMouse
                                                    anchors.fill: parent
                                                    hoverEnabled: true
                                                    cursorShape: wv.dragged ? Qt.ClosedHandCursor : Qt.PointingHandCursor
                                                    drag.target: ghost
                                                    drag.threshold: 6

                                                    property bool moved: false

                                                    onPressed: m => {
                                                        wMouse.moved = false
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
                                                                w: wv.width, h: wv.height
                                                            }
                                                        }
                                                    }
                                                    onReleased: {
                                                        if (wMouse.moved)
                                                            ghost.Drag.drop()
                                                        root._dragging = null
                                                    }
                                                    onClicked: {
                                                        if (wMouse.moved)
                                                            return
                                                        DesktopWindows.focus(wv.w.address)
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
