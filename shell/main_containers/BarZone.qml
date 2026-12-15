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
// A gadget's width is measured only while it is in the bar: hidden, its Row lays out nothing and asks for
// next to no room, and taken at its word it would come back, not fit, and give way again, on and on. Out of
// the bar it keeps the width it had last. Coming back wants a little more room than going, so a width that
// moves does not make the zone flicker.
//
// ── Groups ────────────────────────────────────────────────────────────────────
// As glass has it (Theme.glass), the gadgets of one `group` (BarConfig) shown next to one another are drawn
// in one container, the first of them carrying it under the rest; each opens its own still. A group's ends
// lights up while the page its group opens (BarConfig.groupPages) is shown, and hands that page to its
// gadgets (BarChip.groupPage). A group's ends take `Theme.glass.groupPadding` more room, and within it the gadgets go without the zone's spacing, their
// own padding between them; both are counted when the zone fits its gadgets.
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
    // A width below 0: not measured (the gadget is not in the bar), the last one holds.
    function _report(id: string, shown: bool, width: real): void {
        if (_shown[id] !== shown) {
            const s = Object.assign({}, _shown)
            s[id] = shown
            _shown = s
        }
        if (width >= 0 && Math.abs((_widths[id] ?? -1) - width) >= 1) {
            const w = Object.assign({}, _widths)
            w[id] = width
            _widths = w
        }
        refit.restart()
    }

    // The ids given way.
    property var collapsed: []

    // ── Groups ────────────────────────────────────────────────────────────────
    readonly property bool _grouping: Theme.glass.enabled
    readonly property real _groupPad: _grouping ? Theme.glass.groupPadding : 0
    // The runs of one group among `list`, in order: [{ group, first, last }] by id.
    function _runs(list: var): var {
        const out = []
        for (const e of list) {
            const g = root._grouping ? (e.group ?? "") : ""
            const run = out.length > 0 ? out[out.length - 1] : null
            if (g !== "" && run && run.group === g) {
                run.last = e.id
                run.count++
            } else {
                out.push({ "group": g, "first": e.id, "last": e.id, "count": 1 })
            }
        }
        return out.filter(r => r.group !== "")
    }
    // The groups as shown: the gadgets in the bar, shown and not given way.
    readonly property var _shownRuns: {
        const list = placed.filter(e => _shown[e.id] && !collapsed.includes(e.id))
        const runs = _runs(list)
        // Each run's members, in order.
        for (const r of runs) {
            const a = list.findIndex(e => e.id === r.first)
            r.members = list.slice(a, a + r.count).map(e => e.id)
        }
        return runs
    }
    // A gadget's room at its start and its end, as the first or last of a run; within one, less the spacing.
    function _padStart(id: string): real {
        if (_shownRuns.some(r => r.first === id))
            return _groupPad
        return _shownRuns.some(r => r.members.includes(id)) ? -root.spacing : 0
    }
    function _padEnd(id: string): real { return _shownRuns.some(r => r.last === id) ? _groupPad : 0 }
    // The run a gadget carries the container of, as its first; null where none.
    function _runOf(id: string): var { return _shownRuns.find(r => r.first === id) ?? null }

    // Each gadget's item by id, and a count that moves when the row is laid out again: a container spans
    // its run by them.
    property var _items: ({})
    property int _laidOut: 0
    onPositioningComplete: _laidOut++

    // How wide `list` lays out: the gadgets, the spacing between them — none within a group —, and the
    // room at either end of each group.
    function _span(list: var): real {
        const gap = root.spacing
        const widths = list.reduce((a, e) => a + (_widths[e.id] ?? 0), 0)
        const runs = _runs(list)
        const inside = runs.reduce((a, r) => a + r.count - 1, 0)
        const gaps = Math.max(0, list.length - 1 - inside)
        return widths + gaps * gap + runs.length * 2 * _groupPad
    }

    function _fitting(room: real): var {
        const shown = placed.filter(e => _shown[e.id])
        const gap = root.spacing
        const menuShown = entries.some(e => e.mode === "menu" && _menuShown(e))
        const more = more_.implicitWidth + gap
        if (_span(shown) + (menuShown ? more : 0) <= room)
            return []
        // The order to give way in: the lowest priority first, then the nearest the middle.
        const inner = e => root.zone === "right" ? -shown.indexOf(e) : shown.indexOf(e)
        const order = shown.filter(e => e.priority < 100)
            .sort((a, b) => (a.priority - b.priority) || (inner(b) - inner(a)))
        const out = []
        let left = shown
        for (const e of order) {
            if (_span(left) + more <= room)
                break
            left = left.filter(x => x.id !== e.id)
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
        delegate: Item {
            id: slot
            required property var modelData
            readonly property var entry: modelData
            readonly property var g: root.catalog[entry.id]
            readonly property bool relevant: !slot.g.relevant || slot.g.relevant()
            readonly property bool shown: slot.relevant || slot.entry.mode === "always"
            readonly property real padStart: root._padStart(slot.entry.id)
            readonly property var run: root._runOf(slot.entry.id)

            anchors.verticalCenter: parent ? parent.verticalCenter : undefined
            implicitWidth: gadget.implicitWidth + slot.padStart + root._padEnd(slot.entry.id)
            implicitHeight: gadget.implicitHeight
            visible: slot.shown && !root.collapsed.includes(slot.entry.id)

            // The container of its run, the first's, under the gadgets that follow.
            Rectangle {
                visible: slot.run !== null
                z: -1
                anchors.verticalCenter: parent.verticalCenter
                height: Theme.glass.groupHeight
                width: {
                    void root._laidOut
                    const last = slot.run ? root._items[slot.run.last] : null
                    return last ? last.x + last.width - slot.x : slot.width
                }
                radius: Theme.glass.radiusGroup
                readonly property string page: slot.run ? (BarConfig.groupPages[slot.run.group] ?? "") : ""
                readonly property bool open: page !== "" && PanelManager.isPageOpen(page)
                color: open ? Theme.glass.selectFill : Theme.glass.chipFill
                border.width: 1
                border.color: open ? Theme.glass.selectBorder : Theme.glass.chipBorder
            }

            Loader {
                id: gadget
                x: slot.padStart
                anchors.verticalCenter: parent.verticalCenter
                sourceComponent: slot.g.chip
                opacity: slot.relevant ? 1 : 0.45
            }
            Binding {
                target: gadget.item
                property: "groupPage"
                value: root._grouping ? (BarConfig.groupPages[slot.entry.group ?? ""] ?? "") : ""
                when: gadget.item !== null && gadget.item.groupPage !== undefined
            }

            function _say(): void { root._report(slot.entry.id, slot.shown, slot.visible ? gadget.implicitWidth : -1) }
            onShownChanged: _say()
            onVisibleChanged: _say()
            Connections {
                target: gadget
                function onImplicitWidthChanged(): void { slot._say() }
            }
            Component.onCompleted: {
                root._items[slot.entry.id] = slot
                _say()
            }
            Component.onDestruction: {
                if (root._items[slot.entry.id] === slot)
                    delete root._items[slot.entry.id]
            }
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
