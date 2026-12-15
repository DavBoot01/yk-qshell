pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland

import qs
import qs.themes
import qs.services
import qs.containers
import qs.widgets

// BarContainer — the bar: three tabs hanging from the screen's edge, each with its pill.
//
// One PanelWindow per screen spans the full edge. Inside, the strip (barStrip) is the bar's band: it paints
// nothing itself, and holds the three pills (left / center / right) and one BarTab behind each, bound to
// its pill's geometry so it follows the pill's width animation.
//
// ── Auto-hide ─────────────────────────────────────────────────────────────────
// Controlled by Theme.bar.autoHide.enabled (default: false = always visible).
// When enabled, barStrip slides off the screen edge when idle.
// The bar reveals when:
//   • the cursor enters the thin hover zone at the screen edge, or
//   • the Super key is held long enough (superShowDelay timer fires).
// The exclusive zone is set to 0 while hidden so windows can use that space.
//
// The input mask (_maskTarget) always exposes at least hoverRegionHeight pixels
// at the top of the window so hover events reach the window even when hidden.
//
// ── Panels ────────────────────────────────────────────────────────────────────
// A chip opens its panel in a window of its own (OverlayPanel: CenterDropdown, SidePanelRight); the bar
// never changes shape for it, and holds no keyboard.
//
// ── Glass ─────────────────────────────────────────────────────────────────────
// With Theme.glass.enabled the tabs give way to three islands of glass (GlassPanel), one around each pill,
// floating below the edge; the space reserved ends `Theme.bar.pill.verticalMargin` below the islands, as it
// starts above them.
//
// ── Scale ─────────────────────────────────────────────────────────────────────
// Each monitor's bar is drawn `Appearance.scale` times its size: the strip is laid out at its own size, in
// the screen's width divided by the scale, and enlarged whole. The window and the space it reserves are in
// the screen's pixels.
//
// ── Blur ──────────────────────────────────────────────────────────────────────
// The compositor's, by a layer rule on the namespace (README, Blur).
Scope {
    id: root

    // "top" | "bottom"
    property string position: "top"

    // Side pills' distance from the screen's sides: room for a side tab's
    // margin, flare and padding when the tabs stand off the corners.
    readonly property real _sideMargin: !Theme.bar.tabFlushEdges
        ? Theme.bar.tabEdgeMargin + Theme.bar.tabFlare + Theme.bar.tabPadding
        : Theme.bar.horizontalMargin

    // Content slots — bound in Bar.qml
    property Component leftContent:   null
    property Component centerContent: null
    property Component rightContent:  null

    // A right click on the strip where no chip is: the bar's settings (Bar.qml), on that screen.
    signal stripRightClicked(var screen)

    // ── Bar window (one per screen) ───────────────────────────────────────────
    Variants {
        model: Quickshell.screens
        delegate: PanelWindow {
            id: barWindow
            required property ShellScreen modelData
            screen: modelData
            // The screen's size; 0 once the screen is gone, while the window is let go.
            readonly property real _screenWidth:  barWindow.modelData?.width ?? 0
            readonly property real _screenHeight: barWindow.modelData?.height ?? 0

            WlrLayershell.namespace:     "myshell:bar"
            WlrLayershell.layer:         WlrLayer.Top
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

            color: "transparent"

            anchors {
                top:    root.position === "top"
                bottom: root.position === "bottom"
                left:   true
                right:  true
            }

            // ── Visibility state ──────────────────────────────────────────────

            // True after _superTimer fires — cleared when Super is released.
            property bool _superShow: false

            // mustShow: true when the strip should be visible.
            //   • Always true when auto-hide is disabled.
            //   • Forced false when barOpen=false or screenLocked=true.
            //   • Otherwise: hover or super-reveal.
            readonly property bool _mustShow: GlobalStates.barOpen
                && !GlobalStates.screenLocked
                && (!Theme.bar.autoHide.enabled
                    || hoverRegion.containsMouse
                    || barWindow._superShow)

            // ── Sizing ────────────────────────────────────────────────────────

            // Reserved screen edge height (strut) when the bar is shown.
            readonly property real _scale: Appearance.scale(barWindow.modelData)
            readonly property real _reservedHeight: Math.round(Theme.sizes.barHeight * barWindow._scale)

            implicitHeight: barWindow._reservedHeight

            // Exclusive zone: reserve screen space only while strip is visible; with glass, down to the
            // islands' bottom and as much again as above them.
            exclusiveZone: !barWindow._mustShow ? 0
                : Theme.glass.enabled ? barWindow._reservedHeight - Math.round(Theme.bar.pill.verticalMargin * barWindow._scale)
                : barWindow._reservedHeight

            // ── Input mask ────────────────────────────────────────────────────
            // _maskTarget dynamically covers the visible strip area.
            // When hidden it shrinks to a thin hover zone so cursor events still
            // reach the window and can trigger the reveal.
            mask: Region { item: _maskTarget }

            Item {
                id: _maskTarget
                y: 0
                width: parent.width
                // Bottom edge tracks the bottom of barStrip in window coordinates.
                // Math.max ensures the hover zone is never smaller than hoverRegionHeight.
                height: Math.max(
                    barStrip.y + barStrip.height * barStrip.scale,
                    Theme.bar.autoHide.hoverRegionHeight
                )
            }

            // ── Hover detection ───────────────────────────────────────────────
            // Fills the window but is only reached within the mask area.
            // containsMouse fires when cursor is in the thin reveal zone (hidden)
            // or anywhere over the strip (shown).
            MouseArea {
                id: hoverRegion
                anchors.fill: parent
                hoverEnabled: true
                propagateComposedEvents: true
                acceptedButtons: Qt.NoButton
            }

            // ── Super-key reveal ──────────────────────────────────────────────
            // A single-shot timer delays the reveal so quick Super shortcuts
            // (launcher, WM binds) don't accidentally flash the bar.
            Timer {
                id: _superTimer
                interval: Theme.bar.autoHide.superShowDelay
                repeat:   false
                onTriggered: barWindow._superShow = true
            }

            Connections {
                target:  GlobalStates
                enabled: Theme.bar.autoHide.enabled && Theme.bar.autoHide.showOnSuper

                function onSuperDownChanged(): void {
                    if (GlobalStates.superDown) {
                        _superTimer.restart()
                    } else {
                        _superTimer.stop()
                        barWindow._superShow = false
                    }
                }
            }

            // ── Strip ─────────────────────────────────────────────────────────
            Item {
                id: barStrip

                width: parent.width / barWindow._scale
                height: Theme.sizes.barHeight
                scale: barWindow._scale
                transformOrigin: Item.TopLeft

                // Shown at the edge; hidden, slid off it.
                y: barWindow._mustShow ? 0 : -barStrip.height * barStrip.scale

                Behavior on y {
                    NumberAnimation {
                        duration:    Theme.animation.duration
                        easing.type: Easing.OutCubic
                    }
                }

                // ── Strip-level dismiss ───────────────────────────────────────
                // Closes any open overlay panel when clicking on empty bar space.
                // z: -1 keeps it below the pills, so chip clicks are handled
                // exclusively by the chips themselves.
                MouseArea {
                    anchors.fill: parent
                    z: -1
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    onClicked: mouse => {
                        if (mouse.button === Qt.RightButton)
                            root.stripRightClicked(barWindow.modelData)
                        else if (PanelManager.activePanelId !== "")
                            PanelManager.close()
                    }
                }

                // ── Tabs ──────────────────────────────────────────────────────
                // Behind the pills; each spans its pill plus padding plus flares.
                BarTab {
                    visible:    !Theme.glass.enabled
                    readonly property bool _flush: Theme.bar.tabFlushEdges
                    x:          _flush ? 0 : leftPill.x - Theme.bar.tabPadding - flare
                    width:      leftPill.x + leftPill.width + Theme.bar.tabPadding + flare - x
                    height:     parent.height
                    flareLeft:  !_flush
                    fillColor:  Theme.bar.background
                    radius:     Theme.bar.tabRadius
                    flare:      Theme.bar.tabFlare
                    sheen:      Theme.surface.sheen
                    rimColor:   Theme.surface.rimColor
                    rimWidth:   Theme.surface.rimWidth
                    mirrored:   root.position === "bottom"
                }
                BarTab {
                    visible:    !Theme.glass.enabled
                    x:          centerPill.x - Theme.bar.tabPadding - flare
                    width:      centerPill.width + (Theme.bar.tabPadding + flare) * 2
                    height:     parent.height
                    fillColor:  Theme.bar.background
                    radius:     Theme.bar.tabRadius
                    flare:      Theme.bar.tabFlare
                    sheen:      Theme.surface.sheen
                    rimColor:   Theme.surface.rimColor
                    rimWidth:   Theme.surface.rimWidth
                    mirrored:   root.position === "bottom"
                }
                BarTab {
                    visible:    !Theme.glass.enabled
                    readonly property bool _flush: Theme.bar.tabFlushEdges
                    x:          rightPill.x - Theme.bar.tabPadding - flare
                    width:      (_flush ? parent.width : rightPill.x + rightPill.width + Theme.bar.tabPadding + flare) - x
                    height:     parent.height
                    flareRight: !_flush
                    fillColor:  Theme.bar.background
                    radius:     Theme.bar.tabRadius
                    flare:      Theme.bar.tabFlare
                    sheen:      Theme.surface.sheen
                    rimColor:   Theme.surface.rimColor
                    rimWidth:   Theme.surface.rimWidth
                    mirrored:   root.position === "bottom"
                }

                // ── Islands ───────────────────────────────────────────────────
                // With glass, in place of the tabs: each pill floats in an island as big as it is.
                GlassPanel {
                    visible: Theme.glass.enabled
                    x:       leftPill.x
                    y:       leftPill.y
                    width:   leftPill.width
                    height:  leftPill.height
                    radius:  Theme.glass.radiusIsland
                }
                GlassPanel {
                    visible: Theme.glass.enabled
                    x:       centerPill.x
                    y:       centerPill.y
                    width:   centerPill.width
                    height:  centerPill.height
                    radius:  Theme.glass.radiusIsland
                }
                GlassPanel {
                    visible: Theme.glass.enabled
                    x:       rightPill.x
                    y:       rightPill.y
                    width:   rightPill.width
                    height:  rightPill.height
                    radius:  Theme.glass.radiusIsland
                }

                // ── Room for the side pills ───────────────────────────────────
                // Each side has half the strip, less the centre pill's half, its margin to the screen's side,
                // and the gap a tab's padding and flares take on either side of the centre's.
                readonly property real _sideGap: Theme.bar.tabPadding * 2 + Theme.bar.tabFlare * 2 + 8
                readonly property real _sideRoom: Math.floor(barStrip.width / 2 - centerPill.width / 2
                    - root._sideMargin - barStrip._sideGap)

                // ── Left pill ─────────────────────────────────────────────────
                BarPill {
                    id: leftPill
                    maxWidth: barStrip._sideRoom
                    anchors {
                        left:           parent.left
                        leftMargin:     root._sideMargin
                        verticalCenter: parent.verticalCenter
                    }
                    screen:    barWindow.modelData
                    contentAlign: "left"
                    content:   root.leftContent
                }

                // ── Center pill ───────────────────────────────────────────────
                BarPill {
                    id: centerPill
                    anchors.centerIn: parent
                    screen:    barWindow.modelData
                    content:   root.centerContent
                }

                // ── Right pill ────────────────────────────────────────────────
                BarPill {
                    id: rightPill
                    maxWidth: barStrip._sideRoom
                    anchors {
                        right:          parent.right
                        rightMargin:    root._sideMargin
                        verticalCenter: parent.verticalCenter
                    }
                    screen:    barWindow.modelData
                    contentAlign: "right"
                    content:   root.rightContent
                }
            }
        }
    }
}
