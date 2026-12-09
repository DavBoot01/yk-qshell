pragma ComponentBehavior: Bound

import QtQuick

import qs.themes
import qs.services
import qs.containers

// BarZone — one zone of the bar (left, center, right): its gadgets as BarConfig lays them out, each drawn by
// the bar's catalogue (`catalog`: id → { chip, relevant, alert }).
//
// A gadget in mode `auto` shows while `relevant()` holds (no `relevant`: always); `always` shows it anyway,
// dimmed while it has nothing to show; `menu` puts it in the "…" bubble only; `off` not at all.
//
// ── Giving way ────────────────────────────────────────────────────────────────
// With `maxWidth` set (the room the zone has on its monitor), the gadgets that do not fit give way, the
// lowest priority first — and among equals the one nearest the middle of the screen —, to a "…" chip on the
// zone's inner side, which opens them in a bubble (BarOverflow). A gadget of priority 100 never gives way.
// The "…" carries a dot where a gadget behind it has something to say (`alert()`: 1, 2 the louder).
// Widths are those the gadgets ask for, laid out or not, so giving way does not change what is measured;
// coming back wants a little more room than going, so a width that moves does not make the zone flicker.
Row {
    id: root

    required property string zone
    required property var catalog
    // The room, inside the pill; below 0, as much as it takes.
    property real maxWidth: -1

    // Its monitor's name, and the "…" chip in use, for `qs ipc call bar more`.
    readonly property string screenName: more_._resolvedScreen?.name ?? ""
    readonly property Item moreChip: root.zone === "right" ? more_ : moreAfter
    Component.onCompleted: BarOverflow.register(root)
    Component.onDestruction: BarOverflow.unregister(root)

    spacing: Theme.bar.itemSpacing
    layoutDirection: Qt.LeftToRight

    // ── The gadgets ───────────────────────────────────────────────────────────
    readonly property var entries: (BarConfig.layout[root.zone] ?? []).filter(e => e.mode !== "off" && catalog[e.id])
    // Those in the bar, in order; those of mode `menu` go only to the bubble.
    readonly property var placed: entries.filter(e => e.mode !== "menu")

    // What each delegate says of itself, by id: shown (it has something to show, or `always`), its width.
    property var _shown: ({})
    property var _widths: ({})
    function _report(id: string, shown: bool, width: real): void {
        if (_shown[id] !== shown) {
            const s = Object.assign({}, _shown)
            s[id] = shown
            _shown = s
        }
        if (Math.abs((_widths[id] ?? -1) - width) >= 1) {
            const w = Object.assign({}, _widths)
            w[id] = width
            _widths = w
        }
        refit.restart()
    }

    // The ids given way.
    property var collapsed: []

    function _fitting(room: real): var {
        const shown = placed.filter(e => _shown[e.id])
        const gap = root.spacing
        let total = shown.reduce((a, e) => a + (_widths[e.id] ?? 0) + gap, 0) - (shown.length > 0 ? gap : 0)
        const menuShown = entries.some(e => e.mode === "menu" && _menuShown(e))
        const more = more_.implicitWidth + gap
        if (total + (menuShown ? more : 0) <= room)
            return []
        // The order to give way in: the lowest priority first, then the nearest the middle.
        const inner = e => root.zone === "right" ? -shown.indexOf(e) : shown.indexOf(e)
        const order = shown.filter(e => e.priority < 100)
            .sort((a, b) => (a.priority - b.priority) || (inner(b) - inner(a)))
        const out = []
        total += more
        for (const e of order) {
            if (total <= room)
                break
            total -= (_widths[e.id] ?? 0) + gap
            out.push(e.id)
        }
        return out
    }
    function _menuShown(e: var): bool {
        const g = catalog[e.id]
        return !g.relevant || g.relevant()
    }

    function _refit(): void {
        if (maxWidth < 0) {
            collapsed = []
            return
        }
        let next = _fitting(maxWidth)
        // Coming back wants 16 px more than going.
        if (next.length < collapsed.length) {
            const strict = _fitting(maxWidth - 16)
            if (strict.length >= collapsed.length)
                return
            next = strict
        }
        if (JSON.stringify(next) !== JSON.stringify(collapsed))
            collapsed = next
    }
    Timer {
        id: refit
        interval: 50
        onTriggered: root._refit()
    }
    onMaxWidthChanged: refit.restart()
    onEntriesChanged: refit.restart()

    // What the bubble holds: those given way, then those of mode `menu` that have something to show.
    readonly property var behind: entries.filter(e =>
        e.mode === "menu" ? root._menuShown(e) : (root.collapsed.includes(e.id) && root._shown[e.id]))
    // The loudest a gadget behind says.
    readonly property int behindAlert: behind.reduce((a, e) => {
        const g = root.catalog[e.id]
        return Math.max(a, g.alert ? g.alert() : 0)
    }, 0)

    // ── The "…", on the inner side: before the gadgets on the right ──────────
    BarChip {
        id: more_
        anchors.verticalCenter: parent.verticalCenter
        visible: root.zone === "right" && root.behind.length > 0
        takesClick: true
        onClicked: BarOverflow.toggle(more_, root)
        content: moreContent
    }

    Repeater {
        model: root.placed
        delegate: Loader {
            id: slot
            required property var modelData
            readonly property var entry: modelData
            readonly property var g: root.catalog[entry.id]
            readonly property bool relevant: !slot.g.relevant || slot.g.relevant()
            readonly property bool shown: slot.relevant || slot.entry.mode === "always"

            anchors.verticalCenter: parent ? parent.verticalCenter : undefined
            sourceComponent: slot.g.chip
            visible: slot.shown && !root.collapsed.includes(slot.entry.id)
            opacity: slot.relevant ? 1 : 0.45

            function _say(): void { root._report(slot.entry.id, slot.shown, slot.implicitWidth) }
            onShownChanged: _say()
            onImplicitWidthChanged: _say()
            Component.onCompleted: _say()
        }
    }

    BarChip {
        id: moreAfter
        anchors.verticalCenter: parent.verticalCenter
        visible: root.zone !== "right" && root.behind.length > 0
        takesClick: true
        onClicked: BarOverflow.toggle(moreAfter, root)
        content: moreContent
    }

    Component {
        id: moreContent
        Item {
            implicitWidth: dots.implicitWidth
            implicitHeight: dots.implicitHeight
            Text {
                id: dots
                text: "󰇘"
                color: Theme.widget.textColor
                font.family: Theme.widget.fontFamily
                font.pixelSize: Theme.widget.fontSize
            }
            // Something behind it has something to say.
            Rectangle {
                visible: root.behindAlert > 0
                width: 6; height: 6; radius: 3
                anchors { right: dots.right; top: dots.top; rightMargin: -3 }
                color: root.behindAlert > 1 ? Theme.widget.colorCritical : Theme.colors.primary
            }
        }
    }
}
