pragma ComponentBehavior: Bound

import QtQuick

import qs.themes

// BarPill — the container of a zone's gadgets, inside its tab: no chrome of its own unless `filled`
// (Theme.bar.pill.filled), then a background and a border.
//
// Sizing:
//   Height is fixed: Theme.sizes.barHeight − Theme.bar.pill.verticalMargin * 2
//   Width adapts to content: contentLoader.implicitWidth + horizontalPadding * 2,
//   floored at Theme.bar.pill.minWidth. Width changes animate via Behavior.
//   With Theme.bar.pill.holdWidth the width only grows at once; it shrinks
//   after the content has stayed narrower for holdRelease ms. The content
//   then sits at `contentAlign` inside the held room.
//
// Usage:
//   BarPill {
//       content: Component { Text { text: "Hello" } }
//   }
Item {
    id: root

    // Required: the widget to load inside this pill.
    required property Component content

    // Screen this pill is rendered on — set by BarContainer.
    // Propagated down to BarChip via the parent chain so chips can pass
    // the correct screen to PanelManager when opening overlay panels.
    property var screen: null

    // Look — all default from Theme.bar.pill.*
    property bool   filled:            Theme.bar.pill.filled
    property color  background:        Theme.bar.pill.background
    property color  borderColor:       Theme.bar.pill.borderColor
    property real   borderWidth:       Theme.bar.pill.borderWidth
    property real   radius:            Theme.bar.pill.radius
    property real   horizontalPadding: Theme.bar.pill.horizontalPadding

    // "left" | "center" | "right" — where the content sits when the pill is
    // wider than it (held width). Side pills align to the screen's side.
    property string contentAlign: "center"

    // The most the pill may be wide on its monitor; below 0, as wide as its content. Handed to the content
    // as `maxWidth`, less the padding, where the content has one (BarZone), so it can give way.
    property real maxWidth: -1
    Binding {
        target: contentLoader.item
        property: "maxWidth"
        value: root.maxWidth < 0 ? -1 : Math.max(0, root.maxWidth - root.horizontalPadding * 2)
        when: contentLoader.item !== null && contentLoader.item.maxWidth !== undefined
    }

    // ── Sizing ────────────────────────────────────────────────────────────────

    // Height is fixed; widgets must adapt to it, not define it.
    height: Theme.sizes.barHeight - Theme.bar.pill.verticalMargin * 2

    // Width the content asks for, never narrower than minWidth.
    readonly property real _natural: Math.max(
        contentLoader.implicitWidth + root.horizontalPadding * 2,
        Theme.bar.pill.minWidth
    )

    // Widest width held (holdWidth); follows _natural up at once, down only
    // when _releaseTimer fires.
    property real _held: 0

    on_NaturalChanged: {
        if (root._natural >= root._held) {
            root._held = root._natural
            _releaseTimer.stop()
        } else if (!_releaseTimer.running) {
            _releaseTimer.start()
        }
    }

    Timer {
        id: _releaseTimer
        interval: Theme.bar.pill.holdRelease
        onTriggered: root._held = root._natural
    }

    // Held within its room only: past it, it would lie over the next pill.
    width: {
        if (!Theme.bar.pill.holdWidth)
            return root._natural
        const held = root.maxWidth < 0 ? root._held : Math.min(root._held, root.maxWidth)
        return Math.max(held, root._natural)
    }

    Behavior on width {
        NumberAnimation {
            duration:    Theme.bar.pill.widthAnimationDuration
            easing.type: Theme.bar.pill.widthAnimationEasing
        }
    }

    // ── Background ────────────────────────────────────────────────────────────

    Rectangle {
        id: pillBackground
        anchors.fill: parent
        radius: root.radius

        visible: root.filled
        color: root.background
        border.color: root.borderColor
        border.width: root.borderWidth
    }

    // ── Content ───────────────────────────────────────────────────────────────

    // Loader height is pinned to the pill height — widgets must fit within it.
    Loader {
        id: contentLoader
        anchors.verticalCenter: parent.verticalCenter
        x: root.contentAlign === "left"  ? root.horizontalPadding
         : root.contentAlign === "right" ? root.width - root.horizontalPadding - width
         : Math.round((root.width - width) / 2)
        height: root.height
        sourceComponent: root.content
    }
}
