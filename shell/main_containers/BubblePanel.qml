pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Wayland

import qs.themes
import qs.services
import qs.widgets

// BubblePanel — the speech bubble: a small panel whose tip points at the thing
// it edits. One for the shell (shell.qml); a module shows its content in it
// through a BubbleMenu, which asks PanelManager (panel "bubble") with the
// content, the item to point at (bubbleAnchor) and the body's width
// (bubbleWidth). The content is made as the bubble opens, in a column as wide
// as the body, and let go once it has closed; its height sizes the bubble.
//
// ── Placement ─────────────────────────────────────────────────────────────────
//   On the anchor's screen. Below the anchor when it sits in the top half of
//   its screen (tip up), above it otherwise (tip down). The body is centred on
//   the anchor's horizontal centre and clamped to the screen, less
//   Theme.bubble.screenMargin; the tip follows the anchor's centre, clamped to
//   the body's straight edge. The anchor's place is read at open().
//
// ── Window ────────────────────────────────────────────────────────────────────
//   One layer-shell window over the whole screen (layer Overlay, namespace
//   "myshell:bubble", so Hyprland blurs it like the other panels; the
//   transparent rest falls under the blur rule's ignore_alpha). While open it
//   takes the whole screen's input and the keyboard (Exclusive), so a text
//   field in it gets the keys at once; while it closes, only the bubble's.
//
// ── Scale ─────────────────────────────────────────────────────────────────────
//   Drawn `_ui` times its size (Appearance.panelScale, its monitor's): laid out in a scene of the screen's
//   size divided by it, enlarged whole. The anchor's place is kept in the scene's pixels.
//
// ── Glass ─────────────────────────────────────────────────────────────────────
//   With Theme.glass.enabled the body is a GlassPanel in place of the shape,
//   with no tip (the theme gives it no height).
//
// ── Dismiss ───────────────────────────────────────────────────────────────────
//   Escape (a key the content does not take), a press outside the bubble,
//   another panel opening, or the module's hide(). Another bubble asked for
//   while it is open takes its place at once.
//
// ── Motion ────────────────────────────────────────────────────────────────────
//   It grows out of its tip: from Theme.bubble.fromScale, sliding
//   Theme.bubble.rise away from the anchor, fading in; closing runs backwards.
//   A reversal mid-way takes the share of the time that is left.
PanelWindow {
    id: win

    readonly property string panelId: "bubble"
    // The body's width; its height is the content's.
    property real bodyWidth: 280

    readonly property bool opened: win._opened

    // ── Following PanelManager ────────────────────────────────────────────────
    // What is shown: the content id, and the content made from PanelManager's Component.
    property string _shownId: ""
    property Item _item: null

    function _sync(): void {
        const wanted = PanelManager.activePanelId === win.panelId
        if (!wanted) {
            win.close()
            return
        }
        if (win._opened && win._shownId === PanelManager.activeContentId)
            return
        win._open(PanelManager.bubbleAnchor, PanelManager.activeContentId, PanelManager.activeContent,
                  PanelManager.bubbleWidth)
    }
    Connections {
        target: PanelManager
        function onActivePanelIdChanged(): void { Qt.callLater(win._sync) }
        function onActiveContentIdChanged(): void { Qt.callLater(win._sync) }
    }

    function _open(anchor: Item, id: string, content: Component, width: real): void {
        if (!anchor || !content)
            return
        win._anchor = anchor
        win.bodyWidth = width
        win._place()
        win._opened = true
        closing.stop()
        opening.duration = Theme.bubble.openDuration * (1 - win._p)
        opening.restart()
        // The keyboard first, so a content that takes it as it is made keeps it.
        scope.forceActiveFocus()
        win._drop()
        win._shownId = id
        win._item = content.createObject(contentArea)
    }

    function close(): void {
        if (!win._opened)
            return
        win._opened = false
        if (PanelManager.activePanelId === win.panelId)
            PanelManager.close()
        opening.stop()
        closing.duration = Theme.bubble.closeDuration * win._p
        closing.restart()
    }

    function _drop(): void {
        if (win._item)
            win._item.destroy()
        win._item = null
        win._shownId = ""
    }

    // ── State ─────────────────────────────────────────────────────────────────
    property bool _opened: false
    property Item _anchor: null
    property real _p: 0                 // 0 hidden … 1 shown

    readonly property real _ui: Appearance.panelScale(win.screen)

    // The anchor, on its screen, in the scene's pixels: its centre's x, its top and bottom.
    property real _ax: 0
    property real _aTop: 0
    property real _aBottom: 0
    property bool _below: true

    // Where a window lies on its screen, from its layer-shell anchors and
    // margins; a window that is not a PanelWindow counts as at the origin.
    function _origin(w: var, scr: var): point {
        if (!w || !scr || !w.anchors || typeof w.anchors.left !== "boolean")
            return Qt.point(0, 0)
        const a = w.anchors, m = w.margins
        const x = a.left ? m.left : a.right ? scr.width - w.width - m.right : (scr.width - w.width) / 2
        const y = a.top ? m.top : a.bottom ? scr.height - w.height - m.bottom : (scr.height - w.height) / 2
        return Qt.point(x, y)
    }

    function _screenOf(w: var): var {
        return w?.screen ?? null
    }

    function _place(): void {
        const a = win._anchor
        // The window the anchor is in (a PanelWindow, or the layer window
        // behind it): read by duck typing, whatever its type.
        const w = a.QsWindow.window
        const scr = win._screenOf(w) ?? win.screen
        if (scr)
            win.screen = scr
        const r = a.QsWindow.itemRect(a)
        const o = win._origin(w, scr)
        const ui = Appearance.panelScale(scr)
        win._ax      = (o.x + r.x + r.width / 2) / ui
        win._aTop    = (o.y + r.y) / ui
        win._aBottom = (o.y + r.y + r.height) / ui
        win._below   = !scr || (win._aTop + win._aBottom) / 2 < scr.height / ui / 2
    }

    // ── Window ────────────────────────────────────────────────────────────────
    screen: PanelManager.activeScreen

    WlrLayershell.namespace:     "myshell:bubble"
    WlrLayershell.layer:         WlrLayer.Overlay
    WlrLayershell.keyboardFocus: win._opened ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    color:         "transparent"
    // -1: from the screen's edge, whatever the bar reserves, as the anchor's place is counted.
    exclusiveZone: -1
    exclusionMode: ExclusionMode.Ignore
    visible:       win._opened || win._p > 0

    anchors { top: true; bottom: true; left: true; right: true }

    mask: Region { item: win._opened ? scope : bubble }

    NumberAnimation {
        id: opening
        target: win; property: "_p"; to: 1
        easing.type: Easing.OutCubic
    }
    NumberAnimation {
        id: closing
        target: win; property: "_p"; to: 0
        easing.type: Easing.InCubic
        onFinished: win._drop()
    }

    // ── Geometry ──────────────────────────────────────────────────────────────
    readonly property real _tipW: Theme.bubble.tipWidth
    readonly property real _tipH: Theme.bubble.tipHeight
    readonly property real _pad:  Theme.bubble.padding
    readonly property real _bodyH: contentArea.childrenRect.height + 2 * win._pad
    readonly property real _radius: Math.min(Theme.bubble.radius, win._bodyH / 2, win.bodyWidth / 2)
    readonly property real _bodyX: {
        const m = Theme.bubble.screenMargin
        return Math.max(m, Math.min(win.width / win._ui - win.bodyWidth - m, win._ax - win.bodyWidth / 2))
    }
    // The tip's x, in the bubble.
    readonly property real _tipX: {
        const lo = win._radius + win._tipW / 2 + 1
        return Math.max(lo, Math.min(win.bodyWidth - lo, win._ax - win._bodyX))
    }

    // The outline: the body's rounded rectangle with the tip on its top (below
    // the anchor) or bottom edge, inset by half the rim so the rim stays inside.
    readonly property string _path: {
        const W = win.bodyWidth, H = win._tipH + win._bodyH
        const s = Theme.surface.rimColor.a > 0 ? Theme.surface.rimWidth / 2 : 0
        const r = win._radius, tw = win._tipW / 2, tx = win._tipX
        const L = s, R = W - s
        const T = (win._below ? win._tipH : 0) + s
        const B = (win._below ? H : H - win._tipH) - s
        let d = `M ${L + r} ${T} `
        if (win._below)
            d += `L ${tx - tw} ${T} L ${tx} ${s} L ${tx + tw} ${T} `
        d += `L ${R - r} ${T} A ${r} ${r} 0 0 1 ${R} ${T + r} `
        d += `L ${R} ${B - r} A ${r} ${r} 0 0 1 ${R - r} ${B} `
        if (!win._below)
            d += `L ${tx + tw} ${B} L ${tx} ${H - s} L ${tx - tw} ${B} `
        d += `L ${L + r} ${B} A ${r} ${r} 0 0 1 ${L} ${B - r} `
        d += `L ${L} ${T + r} A ${r} ${r} 0 0 1 ${L + r} ${T} Z`
        return d
    }

    // ── Scene ─────────────────────────────────────────────────────────────────
    FocusScope {
        id: scope
        anchors.fill: parent
        focus: true

        // A key the content leaves: Escape closes.
        Keys.onEscapePressed: win.close()

        // A press outside the bubble closes it.
        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.AllButtons
            enabled: win._opened
            onPressed: win.close()
        }

        Item {
            id: scene
            width:  win.width / win._ui
            height: win.height / win._ui
            scale:  win._ui
            transformOrigin: Item.TopLeft

            Item {
                id: bubble

                x: win._bodyX
                y: win._below ? win._aBottom + Theme.bubble.gap
                              : win._aTop - Theme.bubble.gap - height
                width:  win.bodyWidth
                height: win._tipH + win._bodyH

                opacity: win._p
                transform: [
                    Scale {
                        origin.x: win._tipX
                        origin.y: win._below ? 0 : bubble.height
                        xScale: Theme.bubble.fromScale + (1 - Theme.bubble.fromScale) * win._p
                        yScale: Theme.bubble.fromScale + (1 - Theme.bubble.fromScale) * win._p
                    },
                    Translate {
                        y: (win._below ? -1 : 1) * Theme.bubble.rise * (1 - win._p)
                    }
                ]

                // Presses on the bubble stay in it.
                MouseArea {
                    anchors.fill: parent
                    acceptedButtons: Qt.AllButtons
                }

                GlassPanel {
                    visible: Theme.glass.enabled
                    y:       win._below ? win._tipH : 0
                    width:   parent.width
                    height:  win._bodyH
                    radius:  win._radius
                }
                Shape {
                    anchors.fill: parent
                    visible: !Theme.glass.enabled
                    preferredRendererType: Shape.CurveRenderer

                    ShapePath {
                        strokeColor: Theme.surface.rimColor
                        strokeWidth: Theme.surface.rimColor.a > 0 ? Theme.surface.rimWidth : 0
                        joinStyle:   ShapePath.RoundJoin

                        // Relief (Theme.surface): a sheen from the body's top.
                        fillGradient: LinearGradient {
                            x1: 0; y1: win._below ? win._tipH : 0
                            x2: 0; y2: (win._below ? win._tipH : 0) + win._bodyH
                            GradientStop {
                                position: 0
                                color: {
                                    const c = Theme.bubble.background, k = Theme.surface.sheen
                                    return Qt.rgba(c.r + (1 - c.r) * k, c.g + (1 - c.g) * k, c.b + (1 - c.b) * k, c.a)
                                }
                            }
                            GradientStop { position: 1; color: Theme.bubble.background }
                        }

                        PathSvg { path: win._path }
                    }
                }

                Item {
                    id: contentArea
                    x: win._pad
                    y: (win._below ? win._tipH : 0) + win._pad
                    width: win.bodyWidth - 2 * win._pad
                    height: childrenRect.height
                }
            }
        }
    }
}
