pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls.Basic as QC

import qs.themes
import qs.services
import qs.widgets

// BarSettingsPanel — the bar, arranged: its three zones side by side, each with its gadgets in order. Each
// gadget is moved along its zone and into the next with ← →, and set to one of four ways:
//
//   Auto     shown while it has something to show — a second keyboard layout, a drive plugged in —, as it was
//   Always   shown always, dimmed while it has nothing to show
//   Menu     never in the bar: in the zone's "…" bubble
//   Off      not shown
//
// A gadget is also dragged, by its handle or its name, to any place in any zone: a line shows where it lands.
// A click on the way turns it to the next; the bar follows at once, and BarConfig keeps it in
// ~/.config/yk-qshell/bar.json. "Defaults" puts every gadget back where it started. Where a zone has no room on
// a monitor, its gadgets of lowest priority go behind a "…" by themselves; the priority is shown beside each.
FocusScope {
    id: root

    // Done here (a choice made, an action that leaves): whoever shows it closes it.
    signal done()
    focus: true

    readonly property real preferredWidth: 1020
    readonly property real preferredHeight: 700

    readonly property var _modeLabel: ({ "auto": "Auto", "always": "Always", "menu": "Menu", "off": "Off" })
    readonly property var _modeGlyph: ({ "auto": "󰁨", "always": "󰈈", "menu": "󰇘", "off": "󰈉" })
    readonly property var _zoneLabel: ({ "left": "Left", "center": "Centre", "right": "Right" })

    // ── Dragging ──────────────────────────────────────────────────────────────
    // The gadget dragged (its entry), the cursor in the panel, and where it would land.
    property var _drag: null
    property point _at: Qt.point(0, 0)
    property string _dropZone: ""
    property int _dropIndex: -1
    property var _cols: []      // the zones' columns, by index

    function _dragTo(p: point): void {
        root._at = p
        for (const c of root._cols) {
            if (!c)
                continue
            const q = c.mapFromItem(root, p.x, p.y)
            if (q.x >= 0 && q.x <= c.width) {
                root._dropZone = c.zone
                root._dropIndex = c.indexAt(p)
                return
            }
        }
        root._dropZone = ""
        root._dropIndex = -1
    }
    function _drop(): void {
        if (root._drag && root._dropZone !== "" && root._dropIndex >= 0)
            BarConfig.move(root._drag.id, root._dropZone, root._dropIndex)
        root._drag = null
        root._dropZone = ""
        root._dropIndex = -1
    }

    function _next(mode: string): string {
        const m = BarConfig.modes
        return m[(m.indexOf(mode) + 1) % m.length]
    }

    Keys.onEscapePressed: root.done()

    Item {
        id: header
        anchors { top: parent.top; left: parent.left; right: parent.right }
        height: 52
        Column {
            anchors { left: parent.left; verticalCenter: parent.verticalCenter }
            Text {
                text: "󰒓  " + Translation.tr("The bar")
                color: Theme.widget.textColor
                font.family: Theme.widget.fontFamily
                font.pixelSize: Theme.widget.fontSizeLarge
                font.bold: true
            }
            DimText {
                text: Translation.tr("Auto: when it has something to show · Always: dimmed when it has not · Menu: in the \"…\" · Off")
            }
        }
        Row {
            anchors { right: parent.right; verticalCenter: parent.verticalCenter }
            spacing: 6
            PillButton { glyph: "󰑓"; text: "Defaults"; onClicked: BarConfig.reset() }
        }
    }

    Row {
        id: columns
        anchors { top: header.bottom; topMargin: 12; left: parent.left; right: parent.right; bottom: parent.bottom }
        spacing: 12

        Repeater {
            model: BarConfig.zones
            delegate: Rectangle {
                id: col
                required property string modelData
                required property int index
                readonly property string zone: modelData
                readonly property var items: BarConfig.layout[zone]
                width: (columns.width - columns.spacing * 2) / 3
                height: columns.height
                radius: 12
                color: root._drag && root._dropZone === col.zone
                    ? Qt.rgba(Theme.colors.primary.r, Theme.colors.primary.g, Theme.colors.primary.b, 0.08)
                    : Theme.widget.subtleBackground

                Component.onCompleted: {
                    const c = root._cols.slice()
                    c[col.index] = col
                    root._cols = c
                }

                // Where a gadget dropped at `p` (the panel's) lands: its index among this zone's gadgets, the
                // dragged one left out, as BarConfig.move takes it.
                function indexAt(p: point): int {
                    const ly = list.mapFromItem(root, p.x, p.y).y
                    let n = 0
                    for (let i = 0; i < rows.count; i++) {
                        const r = rows.itemAt(i)
                        if (!r || r.e.id === root._drag?.id)
                            continue
                        if (r.y + r.height / 2 < ly)
                            n++
                    }
                    return n
                }
                // The line's y in the list, before the gadget at `index` (the dragged one left out).
                function lineY(index: int): real {
                    let n = 0, last = 0
                    for (let i = 0; i < rows.count; i++) {
                        const r = rows.itemAt(i)
                        if (!r || r.e.id === root._drag?.id)
                            continue
                        if (n === index)
                            return r.y - 2
                        n++
                        last = r.y + r.height + 1
                    }
                    return last
                }

                Text {
                    id: title
                    anchors { top: parent.top; left: parent.left; topMargin: 10; leftMargin: 12 }
                    text: Translation.tr(root._zoneLabel[col.zone]) + "  ·  " + col.items.filter(e => e.mode !== "off").length
                    color: Theme.widget.textColor
                    font.family: Theme.widget.fontFamily
                    font.pixelSize: Theme.widget.fontSize
                    font.bold: true
                }

                QC.ScrollView {
                    id: scroll
                    anchors { top: title.bottom; topMargin: 8; left: parent.left; right: parent.right; bottom: parent.bottom; margins: 6 }
                    clip: true
                    QC.ScrollBar.horizontal.policy: QC.ScrollBar.AlwaysOff

                    Column {
                        id: list
                        width: scroll.availableWidth
                        spacing: 3

                        // Where the dragged gadget lands.
                        Rectangle {
                            parent: list
                            z: 5
                            visible: root._drag !== null && root._dropZone === col.zone
                            x: 4
                            width: list.width - 8
                            height: 2
                            radius: 1
                            y: visible ? col.lineY(root._dropIndex) : 0
                            color: Theme.colors.primary
                        }

                        Repeater {
                            id: rows
                            model: col.items
                            delegate: Rectangle {
                                id: row
                                required property var modelData
                                required property int index
                                readonly property var e: modelData
                                readonly property bool first: col.index === 0 && row.index === 0
                                readonly property bool last: col.index === 2 && row.index === col.items.length - 1
                                width: parent.width
                                height: 36
                                radius: Theme.rounding.card
                                color: rowHover.hovered ? Theme.widget.hoverBackground : "transparent"
                                opacity: root._drag?.id === row.e.id ? 0.25 : row.e.mode === "off" ? 0.5 : 1
                                HoverHandler { id: rowHover }

                                // Dragged by its handle or its name.
                                MouseArea {
                                    anchors { left: parent.left; top: parent.top; bottom: parent.bottom; right: controls.left }
                                    cursorShape: root._drag ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                                    preventStealing: true
                                    property point _from
                                    onPressed: mouse => _from = Qt.point(mouse.x, mouse.y)
                                    onPositionChanged: mouse => {
                                        const p = mapToItem(root, mouse.x, mouse.y)
                                        if (!root._drag) {
                                            if (Math.abs(mouse.x - _from.x) + Math.abs(mouse.y - _from.y) < 6)
                                                return
                                            root._drag = row.e
                                        }
                                        root._dragTo(p)
                                    }
                                    onReleased: root._drop()
                                    onCanceled: { root._drag = null; root._dropZone = "" }
                                }

                                Text {
                                    id: handle
                                    anchors { left: parent.left; leftMargin: 4; verticalCenter: parent.verticalCenter }
                                    text: "󰇛"
                                    color: Theme.widget.textColorDim
                                    opacity: rowHover.hovered ? 1 : 0.35
                                    font.family: Theme.widget.fontFamily
                                    font.pixelSize: Theme.widget.fontSizeSmall
                                }

                                Text {
                                    id: glyph
                                    anchors { left: handle.right; leftMargin: 6; verticalCenter: parent.verticalCenter }
                                    width: 22
                                    text: row.e.glyph
                                    color: Theme.colors.primary
                                    font.family: Theme.widget.fontFamily
                                    font.pixelSize: Theme.widget.fontSize
                                }
                                Column {
                                    anchors { left: glyph.right; leftMargin: 6; right: controls.left; rightMargin: 6; verticalCenter: parent.verticalCenter }
                                    Text {
                                        width: parent.width
                                        elide: Text.ElideRight
                                        text: Translation.tr(row.e.name)
                                        color: Theme.widget.textColor
                                        font.family: Theme.widget.fontFamily
                                        font.pixelSize: Theme.widget.fontSizeSmall
                                    }
                                    Text {
                                        text: row.e.priority >= 100 ? Translation.tr("never gives way") : Translation.tr("priority") + " " + row.e.priority
                                        color: Theme.widget.textColorDim
                                        font.family: Theme.widget.fontFamily
                                        font.pixelSize: Theme.widget.fontSizeSmall - 2
                                    }
                                }
                                Row {
                                    id: controls
                                    anchors { right: parent.right; rightMargin: 4; verticalCenter: parent.verticalCenter }
                                    spacing: 2

                                    component Knob: Rectangle {
                                        id: knob
                                        property string glyph
                                        property bool live: true
                                        signal hit()
                                        width: 24; height: 24; radius: 6
                                        color: knobHover.hovered && knob.live ? Theme.widget.activeBackground : "transparent"
                                        opacity: knob.live ? 1 : 0.25
                                        Text {
                                            anchors.centerIn: parent
                                            text: knob.glyph
                                            color: Theme.widget.textColor
                                            font.family: Theme.widget.fontFamily
                                            font.pixelSize: Theme.widget.fontSizeSmall
                                        }
                                        HoverHandler { id: knobHover; cursorShape: knob.live ? Qt.PointingHandCursor : Qt.ArrowCursor }
                                        TapHandler { enabled: knob.live; onTapped: knob.hit() }
                                    }

                                    Knob { glyph: "󰁍"; live: !row.first; onHit: BarConfig.step(row.e.id, -1) }
                                    Knob { glyph: "󰁔"; live: !row.last; onHit: BarConfig.step(row.e.id, 1) }

                                    Rectangle {
                                        width: 74; height: 24; radius: 12
                                        color: row.e.mode === "off" ? "transparent"
                                             : Qt.rgba(Theme.colors.primary.r, Theme.colors.primary.g, Theme.colors.primary.b, row.e.mode === "auto" ? 0.14 : 0.28)
                                        border.width: row.e.mode === "off" ? 1 : 0
                                        border.color: Theme.widget.textColorDim
                                        Text {
                                            anchors.centerIn: parent
                                            text: root._modeGlyph[row.e.mode] + " " + Translation.tr(root._modeLabel[row.e.mode])
                                            color: row.e.mode === "off" ? Theme.widget.textColorDim : Theme.colors.primary
                                            font.family: Theme.widget.fontFamily
                                            font.pixelSize: Theme.widget.fontSizeSmall - 1
                                        }
                                        TapHandler {
                                            acceptedButtons: Qt.LeftButton | Qt.RightButton
                                            cursorShape: Qt.PointingHandCursor
                                            // Right click: the way before.
                                            onTapped: (point, button) => {
                                                const m = BarConfig.modes
                                                const i = m.indexOf(row.e.mode)
                                                BarConfig.setMode(row.e.id, button === Qt.RightButton
                                                    ? m[(i - 1 + m.length) % m.length] : root._next(row.e.mode))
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

    // The gadget dragged, under the cursor.
    Rectangle {
        visible: root._drag !== null
        z: 10
        x: root._at.x + 12
        y: root._at.y - height / 2
        width: ghost.implicitWidth + 20
        height: 30
        radius: Theme.rounding.card
        color: Theme.widget.activeBackground
        border.width: 1
        border.color: Theme.colors.primary
        Text {
            id: ghost
            anchors.centerIn: parent
            text: root._drag ? root._drag.glyph + "  " + Translation.tr(root._drag.name) : ""
            color: Theme.widget.textColor
            font.family: Theme.widget.fontFamily
            font.pixelSize: Theme.widget.fontSizeSmall
        }
    }
}
