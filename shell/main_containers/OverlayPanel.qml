pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland

import qs.themes
import qs.services

// OverlayPanel — shared window infrastructure for every PanelManager-driven panel.
//
// One window that is hidden until PanelManager.activePanelId === panelId, then
// slides a panel Rectangle in from `edge` and slides it out again on close.
// Content is PanelManager.activeContent, copied locally so it survives the close
// animation even when another panel has already taken over the manager.
//
// ── Edges ─────────────────────────────────────────────────────────────────────
//   "top"   — window spans the top edge; panel is `panelWidth × panelHeight`,
//             centered, resting `topInset` below the screen edge.
//   "left" / "right" — full-screen window (for the dim layer); panel is
//             `panelWidth` wide and full height.
//   "center" — full-screen window (for the dim layer); panel is
//             `panelWidth × panelHeight` in the middle of the screen, and
//             fades in growing from `scaleFrom` instead of sliding.
//
// ── Screen ────────────────────────────────────────────────────────────────────
//   Always PanelManager.activeScreen, so the panel appears only where the
//   triggering chip was clicked.
//
// ── Dismiss ───────────────────────────────────────────────────────────────────
//   Click outside the panel → PanelManager.close(); Esc closes too (once the
//   panel has keyboard focus: after a click inside it, or at once when
//   `keyboardFocus` is Exclusive).
//   Input mask while visible: "top" panels exclude the bar area, so bar chips
//   stay clickable (switching/toggling pages works); left/right/center panels
//   mask the whole window because their dim layer covers the bar.
//
// Concrete panels only set geometry + style; see CenterDropdown / SidePanelLeft /
// SidePanelRight.
PanelWindow {
    id: win

    required property string panelId

    // "top" | "left" | "right" | "center"
    property string edge: "top"

    property real panelWidth:  0
    property real panelHeight: 0     // ignored for left/right (full height)
    property real scaleFrom:   1     // edge === "center": the panel's scale when hidden
    property real topInset:    0     // edge === "top": gap between screen edge and panel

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

    // false: the panel never opens; another container draws it (the centre
    // panel, when the tab it hangs from grows it — see BarContainer).
    property bool  active: true

    // Dim layer behind the panel (0 = none).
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
    exclusiveZone: 0
    exclusionMode: ExclusionMode.Ignore
    visible:       false

    readonly property bool _isTop:    win.edge === "top"
    readonly property bool _isCenter: win.edge === "center"
    // A panel of its own size, not stretched along an edge.
    readonly property bool _isSized:  win._isTop || win._isCenter

    anchors {
        top:    true
        left:   true
        right:  true
        bottom: !win._isTop
    }

    readonly property real _shadowOverflow: win.shadowEnabled
        ? win.shadowRadius + Math.max(win.shadowOffsetY, 0) : 0

    // Only meaningful for "top"; left/right are stretched by their anchors.
    implicitHeight: win.topInset + win.panelHeight + win._shadowOverflow

    // ── Slide geometry ────────────────────────────────────────────────────────
    readonly property real _shownPos: win.edge === "top"  ? win.topInset
                                    : win.edge === "left" ? 0
                                    : win.width - win.panelWidth
    readonly property real _hiddenPos: win.edge === "top"  ? -win.panelHeight
                                     : win.edge === "left" ? -win.panelWidth
                                     : win.width

    // 0 = fully hidden, 1 = fully shown. The animations drive this, never a
    // coordinate: the window's size is not known when it is mapped (it reports
    // Qt's default width first and the screen's only after the compositor
    // configures it), so the panel's position is bound to the current geometry
    // and follows it, instead of an end point computed against a stale width.
    property real _progress: 0

    // ── Content ───────────────────────────────────────────────────────────────
    property Component _content: null

    // What the panel shows, once loaded: a concrete panel may size itself on it.
    readonly property Item loadedContent: contentLoader.item

    Binding {
        target:      win
        property:    "_content"
        value:       PanelManager.activeContent
        when:        PanelManager.activePanelId === win.panelId
        restoreMode: Binding.RestoreNone
    }

    // ── Input ─────────────────────────────────────────────────────────────────
    Item {
        id: _inputArea
        y:      win._isTop ? win.topInset : 0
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
        anchors.fill: parent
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
        enabled: win.active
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
        duration:    Theme.animation.durationLong
        easing.type: Easing.InCubic
        onFinished: {
            win.visible = false
            win._content = null
        }
    }

    // ── Dim ───────────────────────────────────────────────────────────────────
    Rectangle {
        anchors.fill: parent
        visible: win.dimOpacity > 0
        color:   win.dimColor
        opacity: win.visible ? win._progress * win.dimOpacity : 0
    }

    // ── Panel ─────────────────────────────────────────────────────────────────
    Rectangle {
        id: panel

        width:  win.panelWidth
        height: win._isSized ? win.panelHeight : win.height
        readonly property real _pos: win._hiddenPos + (win._shownPos - win._hiddenPos) * win._progress

        x:      win._isSized ? Math.round((win.width - width) / 2) : panel._pos
        y:      win._isTop    ? panel._pos
              : win._isCenter ? Math.round((win.height - height) / 2)
              : 0

        // "center" fades and grows in place; the edges slide.
        opacity: win._isCenter ? win._progress : 1
        scale:   win._isCenter ? win.scaleFrom + (1 - win.scaleFrom) * win._progress : 1

        color: win.panelColor

        // Relief (Theme.surface): a sheen from the top, and a rim along the edge.
        gradient: Theme.surface.sheen > 0 ? _sheen : null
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
            visible:      Theme.surface.rimColor.a > 0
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

        layer.enabled: win.shadowEnabled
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
    }
}
