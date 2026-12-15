pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland

import qs.themes
import qs.services
import qs.widgets

// OverlayPanel — the window of every panel PanelManager opens: hidden until PanelManager.activePanelId is
// `panelId`, then the panel opens, and on close it goes.
//
// ── Where ─────────────────────────────────────────────────────────────────────
//   "top"     below the bar, `topInset` from the screen's edge, at the centre or at a side (`align`),
//             `margin` from the screen's side there
//   "center"  in the middle of the screen
// The panel is `panelWidth × panelHeight`. Its size is its own: a concrete panel may fit it to its content
// (`loadedContent`), and a change of size while it is open is animated — a panel reshapes by itself; the
// bar never does. On the screen PanelManager.activeScreen, where the chip was clicked.
//
// ── Scale ─────────────────────────────────────────────────────────────────────
// The panel is drawn `uiScale` times its size (Appearance.panelScale, its monitor's), enlarged from where it
// is anchored. Every size here is the panel's own, before it; a concrete panel that takes a share of the
// screen takes it of `roomWidth × roomHeight`, the screen in the panel's own pixels.
//
// ── Opening ───────────────────────────────────────────────────────────────────
// It grows out of where it is anchored — its top edge below the bar, its middle in the centre — from
// `scaleFrom`, fading in; closing runs it backwards. One way for every panel, until the shell's motion is
// designed (Theme.animation).
//
// ── Glass ─────────────────────────────────────────────────────────────────────
// With Theme.glass.enabled the panel is a GlassPanel, as round as `topLeftRadius`, in place of its colour,
// relief and shadow: glass casts none.
//
// ── Dismiss ───────────────────────────────────────────────────────────────────
// A click outside the panel → PanelManager.close(); Esc too (once the panel has the keyboard: after a click
// in it, or at once with `keyboardFocus` Exclusive). The window spans the screen; below the bar (`top`) it
// leaves the bar out of its input, so the bar's chips stay clickable — another chip switches the page.
PanelWindow {
    id: win

    required property string panelId

    // "top" | "center"
    property string placement: "top"
    // placement "top": "center" | "right" | "left"
    property string align: "center"
    // placement "top": from the screen's edge to the panel, and the room left to the screen's side.
    property real topInset: 0
    property real margin:   0

    property real panelWidth:  0
    property real panelHeight: 0
    // The panel's scale while it is hidden.
    property real scaleFrom: 0.94

    // ── Style ─────────────────────────────────────────────────────────────────
    property color panelColor:        "transparent"
    property real  topLeftRadius:     0
    property real  topRightRadius:    0
    property real  bottomLeftRadius:  0
    property real  bottomRightRadius: 0
    property real  contentMargin:     0

    property bool  shadowEnabled:  false
    property real  shadowRadius:   12
    property color shadowColor:    Qt.rgba(0, 0, 0, 0.5)
    property real  shadowOffsetX:  0
    property real  shadowOffsetY:  4

    // Dim layer behind the panel (0 = none); below the bar for a "top" panel.
    property real  dimOpacity: 0
    property color dimColor:   "#000000"

    // OnDemand: the panel takes the keyboard once clicked. Exclusive: at once,
    // for a panel that is typed into as soon as it opens (the launcher).
    property int   keyboardFocus: WlrKeyboardFocus.OnDemand

    // ── Window ────────────────────────────────────────────────────────────────
    screen: PanelManager.activeScreen

    WlrLayershell.namespace:     "myshell:" + win.panelId
    WlrLayershell.layer:         WlrLayer.Overlay
    WlrLayershell.keyboardFocus: win.keyboardFocus

    color:         "transparent"
    // A panel in the middle covers the whole screen, the bar too, and dims all of it (-1: no zone of
    // another surface is kept clear); one below the bar starts under the bar's zone, which stays usable.
    exclusiveZone: win._isTop ? 0 : -1
    exclusionMode: ExclusionMode.Ignore
    visible:       false

    anchors { top: true; bottom: true; left: true; right: true }

    readonly property real uiScale: Appearance.panelScale(win.screen)
    readonly property real roomWidth:  (win.screen ? win.screen.width  : 1280) / win.uiScale
    readonly property real roomHeight: (win.screen ? win.screen.height : 800) / win.uiScale

    readonly property bool _isTop: win.placement === "top"

    // 0 = hidden, 1 = shown. The animations drive this, never a coordinate: the window's size is not known
    // when it is mapped (it reports Qt's default first and the screen's only once the compositor configures
    // it), so the panel's place is bound to the current geometry.
    property real _progress: 0

    // ── Content ───────────────────────────────────────────────────────────────
    // The panel's own content, where it has one (the side panel's pages, the centre's carousel): shown
    // whatever PanelManager.activeContent is, the page chosen by PanelManager.activeContentId. Opened with
    // no content, PanelManager.toggle(panelId, page, null, screen), the panel shows it.
    property Component content: null

    // What it shows: `content`, else PanelManager.activeContent, kept here so it outlives the close animation even when another panel has
    // already taken over the manager.
    property Component _content: null

    // What the panel shows, once loaded: a concrete panel may size itself on it.
    readonly property Item loadedContent: contentLoader.item

    Binding {
        target:      win
        property:    "_content"
        value:       win.content ?? PanelManager.activeContent
        when:        PanelManager.activePanelId === win.panelId
        restoreMode: Binding.RestoreNone
    }

    // ── Input ─────────────────────────────────────────────────────────────────
    Item {
        id: _inputArea
        y:      win._isTop ? win.topInset * win.uiScale : 0
        width:  parent.width
        height: parent.height - y
    }
    mask: Region { item: _inputArea }

    Shortcut {
        sequence:  "Escape"
        enabled:   win.visible
        onActivated: PanelManager.close()
    }

    // z: -1 keeps this below the panel so panel clicks never reach it.
    MouseArea {
        anchors.fill: _inputArea
        z: -1
        onClicked: mouse => {
            const local = mapToItem(panel, mouse.x, mouse.y)
            if (!panel.contains(Qt.point(local.x, local.y)))
                PanelManager.close()
        }
    }

    // ── State transitions ─────────────────────────────────────────────────────
    Connections {
        target: PanelManager
        function onActivePanelIdChanged(): void {
            if (PanelManager.activePanelId === win.panelId) {
                closeAnim.stop()
                win.visible = true
                openAnim.restart()
            } else if (win.visible) {
                openAnim.stop()
                closeAnim.restart()
            }
        }
    }

    NumberAnimation {
        id: openAnim
        target:      win
        property:    "_progress"
        to:          1
        duration:    Theme.animation.durationLong
        easing.type: Easing.OutExpo
    }

    NumberAnimation {
        id: closeAnim
        target:      win
        property:    "_progress"
        to:          0
        duration:    Theme.animation.duration
        easing.type: Easing.InCubic
        onFinished: {
            win.visible = false
            win._content = null
        }
    }

    // ── Dim ───────────────────────────────────────────────────────────────────
    Rectangle {
        anchors.fill: _inputArea
        visible: win.dimOpacity > 0
        color:   win.dimColor
        opacity: win.visible ? win._progress * win.dimOpacity : 0
    }

    // ── Panel ─────────────────────────────────────────────────────────────────
    Rectangle {
        id: panel

        width:  win.panelWidth
        height: win.panelHeight

        x: !win._isTop || win.align === "center" ? Math.round((win.width - width) / 2)
         : win.align === "right" ? win.width - width - win.margin * win.uiScale
         : win.margin * win.uiScale
        y: win._isTop ? win.topInset * win.uiScale : Math.round((win.height - height) / 2)

        // A size that changes while it is open is the panel reshaping itself: animated. Opening keeps its
        // own animation.
        Behavior on width {
            enabled: win._progress >= 1
            NumberAnimation { duration: Theme.animation.durationLong; easing.type: Easing.OutCubic }
        }
        Behavior on height {
            enabled: win._progress >= 1
            NumberAnimation { duration: Theme.animation.durationLong; easing.type: Easing.OutCubic }
        }

        // Grows out of where it is anchored, fading in.
        opacity: win._progress
        scale:   win.uiScale * (win.scaleFrom + (1 - win.scaleFrom) * win._progress)
        transformOrigin: !win._isTop ? Item.Center
                       : win.align === "right" ? Item.TopRight
                       : win.align === "left"  ? Item.TopLeft
                       : Item.Top

        color: Theme.glass.enabled ? "transparent" : win.panelColor

        // Glass, behind the content.
        GlassPanel {
            anchors.fill: parent
            visible: Theme.glass.enabled
            radius:  win.topLeftRadius
        }

        // Relief (Theme.surface): a sheen from the top, and a rim along the edge.
        gradient: Theme.surface.sheen > 0 && !Theme.glass.enabled ? _sheen : null
        Gradient {
            id: _sheen
            GradientStop {
                position: 0
                color: Qt.rgba(win.panelColor.r + (1 - win.panelColor.r) * Theme.surface.sheen,
                               win.panelColor.g + (1 - win.panelColor.g) * Theme.surface.sheen,
                               win.panelColor.b + (1 - win.panelColor.b) * Theme.surface.sheen,
                               win.panelColor.a)
            }
            GradientStop { position: 1; color: win.panelColor }
        }

        Rectangle {
            anchors.fill: parent
            z:            1
            visible:      Theme.surface.rimColor.a > 0 && !Theme.glass.enabled
            color:        "transparent"
            border.color: Theme.surface.rimColor
            border.width: Theme.surface.rimWidth
            topLeftRadius:     win.topLeftRadius
            topRightRadius:    win.topRightRadius
            bottomLeftRadius:  win.bottomLeftRadius
            bottomRightRadius: win.bottomRightRadius
        }

        topLeftRadius:     win.topLeftRadius
        topRightRadius:    win.topRightRadius
        bottomLeftRadius:  win.bottomLeftRadius
        bottomRightRadius: win.bottomRightRadius

        layer.enabled: win.shadowEnabled && !Theme.glass.enabled
        // Drawn as large as it is shown, not enlarged from its own size.
        layer.textureSize: Qt.size(Math.ceil(panel.width * win.uiScale), Math.ceil(panel.height * win.uiScale))
        layer.effect: MultiEffect {
            shadowEnabled:          win.shadowEnabled
            shadowColor:            win.shadowColor
            shadowBlur:             Math.min(win.shadowRadius / 64.0, 1.0)
            shadowHorizontalOffset: win.shadowOffsetX
            shadowVerticalOffset:   win.shadowOffsetY
        }

        Loader {
            id: contentLoader
            anchors.fill:    parent
            anchors.margins: win.contentMargin
            clip:            true
            // Hands the window's focus on to a content that asks for it.
            focus:           true
            sourceComponent: win._content
        }
        // A content that is done (a choice made, an action that leaves) closes the panel.
        Connections {
            target: contentLoader.item
            ignoreUnknownSignals: true
            function onDone(): void { PanelManager.close() }
        }
    }
}
