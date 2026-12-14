pragma ComponentBehavior: Bound

import QtQuick
import qs.themes
import qs.services

// Carousel — a horizontal pager for a panel's pages (the CenterDropdown's).
//
// The panel gives its pages in `pages` ({ id, component }) and its own `panelId`; page map, count, dots
// and loaders all derive from them. The active page is driven by PanelManager.activeContentId. A page's
// `done()` signal closes the panel.
//
// ── Navigation ────────────────────────────────────────────────────────────────
//   • Clicking a bar chip calls PanelManager.toggle/open → activeContentId changes
//     → carousel slides to the matching page.
//   • Dot indicators at the bottom call PanelManager.open with the target contentId.
//   • Horizontal drag snaps to the next/previous page when released past 25% threshold.
//     Rubber-band resistance is applied when dragging past the first/last page.
//   • Scrolling sideways (a touchpad's swipe, a tilted wheel) turns one page per gesture.
//
// ── Loading ───────────────────────────────────────────────────────────────────
//   Pages are lazy-loaded: a page is only instantiated when first needed.
//   Adjacent pages (±1) are pre-loaded as soon as a page becomes active,
//   so dragging to them always reveals a ready view.
//
// ── Animation ────────────────────────────────────────────────────────────────
//   The first open positions the carousel without animation (Qt.callLater trick).
//   Subsequent page changes animate via a NumberAnimation on pagesRow.x.
Item {
    id: root
    clip: true

    // ── Pages ─────────────────────────────────────────────────────────────────
    // The panel this carousel fills, and its pages: `id` is the PanelManager contentId that selects one.
    required property string panelId
    required property var pages

    readonly property int _pageCount: root.pages.length

    function _indexOf(contentId: string): int {
        const i = root.pages.findIndex(p => p.id === contentId)
        return i >= 0 ? i : 0
    }

    readonly property int _targetPage: root._indexOf(PanelManager.activeContentId)

    // ── State ─────────────────────────────────────────────────────────────────
    // JS object: index → true when the page has been activated
    property var  _loadedPages: ({})
    property bool _initialized: false
    property real _dragStartX:  0

    // ── Snap animation ────────────────────────────────────────────────────────
    NumberAnimation {
        id: snapAnim
        target:      pagesRow
        property:    "x"
        duration:    Theme.animation.durationLong
        easing.type: Easing.OutExpo
    }

    // ── Page container ────────────────────────────────────────────────────────
    // pagesRow is wider than the visible area; only one page is visible at a time
    // because root has clip:true. pagesRow.x is managed by snapToPage().
    Item {
        id: pagesRow
        anchors.top:    parent.top
        anchors.bottom: dotRow.top
        anchors.bottomMargin: 4
        width:  root.width * root._pageCount
        // x: managed imperatively by snapToPage() and DragHandler

        Repeater {
            model: root.pages

            delegate: Loader {
                id: pageLoader
                required property int index
                required property var modelData

                active:          !!root._loadedPages[pageLoader.index]
                x:               root.width * pageLoader.index
                width:           root.width
                height:          pagesRow.height
                sourceComponent: pageLoader.modelData.component

                // A page that is done (a choice made, an action that leaves) closes the panel.
                Connections {
                    target: pageLoader.item
                    ignoreUnknownSignals: true
                    function onDone(): void { PanelManager.close() }
                }
            }
        }
    }

    // ── Dot indicators ────────────────────────────────────────────────────────
    Row {
        id: dotRow
        anchors.bottom:           parent.bottom
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottomMargin:     8
        spacing: 8

        Repeater {
            model: root._pageCount
            delegate: Rectangle {
                id: dot

                required property int index

                readonly property bool _active: index === root._targetPage

                width:   8
                height:  8
                radius:  4
                color:   _active ? Theme.colors.primary : Theme.colors.outline
                opacity: _active ? 1.0 : 0.5

                Behavior on color   { ColorAnimation  { duration: Theme.animation.duration } }
                Behavior on opacity { NumberAnimation  { duration: Theme.animation.duration } }

                MouseArea {
                    anchors.fill: parent
                    cursorShape:  Qt.PointingHandCursor
                    // Expand the hit area slightly for easier clicking
                    anchors.margins: -4
                    onClicked: PanelManager.open(
                        root.panelId,
                        root.pages[dot.index].id,
                        PanelManager.activeContent,
                        PanelManager.activeScreen
                    )
                }
            }
        }
    }

    // ── Drag handler ──────────────────────────────────────────────────────────
    DragHandler {
        id: dragHandler
        target:        null       // manual control of pagesRow.x
        xAxis.enabled: true
        yAxis.enabled: false

        onActiveChanged: {
            if (active) {
                snapAnim.stop()
                root._dragStartX = pagesRow.x
                // Pre-load adjacent pages so they're ready when the drag reaches them
                root._preloadAdjacent(root._targetPage)
            } else {
                // Drag ended — decide whether to snap to a new page
                const offset    = pagesRow.x - root._dragStartX
                const threshold = root.width * 0.25
                const cur       = root._targetPage
                let next      = cur

                if (offset < -threshold)
                    next = Math.min(root._pageCount - 1, cur + 1)
                else if (offset > threshold)
                    next = Math.max(0, cur - 1)

                if (next !== cur) {
                    // Navigate to the new page; Connections will trigger the snap
                    PanelManager.open(
                        root.panelId,
                        root.pages[next].id,
                        PanelManager.activeContent,
                        PanelManager.activeScreen
                    )
                } else {
                    // Snap back to current page
                    root.snapToPage(cur, true)
                }
            }
        }

        onTranslationChanged: {
            if (!active) return
            let newX = root._dragStartX + translation.x
            const minX = -(root._pageCount - 1) * root.width
            const maxX = 0
            // Rubber-band: dampen movement past first/last page
            if (newX < minX)      newX = minX + (newX - minX) * 0.3
            else if (newX > maxX) newX = newX * 0.3
            pagesRow.x = newX
        }
    }

    // ── Horizontal scrolling ──────────────────────────────────────────────────
    // A touchpad's sideways swipe, or a wheel's tilt, turns one page per gesture: the deltas add up to a
    // notch, the page turns, and the rest of the gesture is passed over until it pauses. Leftwards, as a
    // horizontal Flickable reads it, is the next page. A vertical scroll is a page's own, and a page that
    // takes a sideways one keeps it: only what it leaves comes here.
    property real _wheelSum: 0
    property bool _wheelSpent: false

    WheelHandler {
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        orientation:     Qt.Horizontal
        target:          null
        onWheel: event => {
            const dx = event.angleDelta.x
            if (dx === 0 || Math.abs(dx) < Math.abs(event.angleDelta.y))
                return
            wheelPause.restart()
            if (root._wheelSpent)
                return
            root._wheelSum += dx
            if (Math.abs(root._wheelSum) < 120)
                return
            const cur  = root._targetPage
            const next = root._wheelSum < 0 ? Math.min(root._pageCount - 1, cur + 1) : Math.max(0, cur - 1)
            root._wheelSum = 0
            root._wheelSpent = true
            if (next !== cur)
                PanelManager.open(root.panelId, root.pages[next].id, PanelManager.activeContent,
                                  PanelManager.activeScreen)
        }
    }
    // The gesture is over once the deltas stop for a moment: the next one turns a page again.
    Timer {
        id: wheelPause
        interval: 250
        onTriggered: {
            root._wheelSum = 0
            root._wheelSpent = false
        }
    }

    // ── React to page changes from PanelManager ───────────────────────────────
    Connections {
        target: PanelManager
        function onActiveContentIdChanged() {
            if (PanelManager.activePanelId !== root.panelId) return
            const idx = root._indexOf(PanelManager.activeContentId)
            root._preloadAdjacent(idx)
            root.snapToPage(idx, root._initialized)
        }
    }

    // Keep the strip aligned when the panel is resized (e.g. other screen).
    onWidthChanged: if (root._initialized) root.snapToPage(root._targetPage, false)

    // ── Lifecycle ─────────────────────────────────────────────────────────────
    Component.onCompleted: {
        const idx = root._indexOf(PanelManager.activeContentId)
        root._preloadAdjacent(idx)
        root.snapToPage(idx, false)         // immediate — no animation on first open
        Qt.callLater(function() { root._initialized = true })
    }

    // ── Helpers ───────────────────────────────────────────────────────────────

    // Snap pagesRow.x to the position of page `idx`.
    // animate=true plays the OutExpo transition; false sets x instantly.
    function snapToPage(idx, animate) {
        snapAnim.stop()
        const targetX = -(idx * root.width)
        if (animate) {
            snapAnim.to = targetX
            snapAnim.start()
        } else {
            pagesRow.x = targetX
        }
    }

    // Mark page `idx` and its neighbours as loaded.
    // Reassigns _loadedPages to trigger Loader.active bindings.
    function _preloadAdjacent(idx) {
        const updated = Object.assign({}, root._loadedPages)
        if (idx > 0)                    updated[idx - 1] = true
        updated[idx]                                     = true
        if (idx < root._pageCount - 1) updated[idx + 1] = true
        root._loadedPages = updated
    }
}
