pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell

import qs.themes
import qs.services

// ScreenEditor — a still just taken, drawn on before it is kept: over the whole of the focused screen, the
// still at its own size (smaller where it does not fit), and a bar of tools under it.
//
//   tools      pen, highlighter, arrow, rectangle, ellipse, text, pixelate (what must not be read)
//   colour     six; width: three
//   undo, redo Ctrl+Z, Ctrl+Shift+Z (or Ctrl+Y)
//   keep       Enter (or Ctrl+S): written over the still, and on the clipboard where the shell's option
//              says so; Esc: the still as it was taken
//
// Keys 1–7 choose a tool. What is drawn is held as shapes in the still's own pixels, and painted again
// whole at every change: an undo is a shape less.
Singleton {
    id: root

    readonly property bool opened: root.path !== ""
    property string path: ""

    function open(path: string): void {
        root.shapes = []
        root.undone = []
        root.drawing = null
        root.path = path
    }

    // ── What is drawn ─────────────────────────────────────────────────────────
    // [{kind, color, width, points: [x, y, …]}]: two points for a figure, many for a line drawn by hand;
    // a text: {kind: "text", color, size, x, y, text}.
    property var shapes: []
    property var undone: []
    property var drawing: null

    property string tool: "pen"
    property color colour: root.colours[0]
    property int widthIndex: 1

    readonly property var colours: ["#e5484d", "#f5a524", "#46a758", "#3e8ed0", "#ffffff", "#111111"]
    readonly property var widths: [3, 6, 12]
    readonly property var tools: [
        { "id": "pen", "glyph": "󰏫", "tip": "Pen" },
        { "id": "marker", "glyph": "󰸱", "tip": "Highlighter" },
        { "id": "arrow", "glyph": "󰁜", "tip": "Arrow" },
        { "id": "rect", "glyph": "󰝣", "tip": "Rectangle" },
        { "id": "ellipse", "glyph": "󰝦", "tip": "Ellipse" },
        { "id": "text", "glyph": "󰊄", "tip": "Text" },
        { "id": "pixelate", "glyph": "󰂵", "tip": "Pixelate" }
    ]

    function add(shape: var): void {
        root.shapes = root.shapes.concat([shape])
        root.undone = []
    }
    function undo(): void {
        if (root.shapes.length === 0)
            return
        root.undone = root.undone.concat([root.shapes[root.shapes.length - 1]])
        root.shapes = root.shapes.slice(0, -1)
    }
    function redo(): void {
        if (root.undone.length === 0)
            return
        root.shapes = root.shapes.concat([root.undone[root.undone.length - 1]])
        root.undone = root.undone.slice(0, -1)
    }

    // The still as it was taken: on the clipboard where asked, and told.
    function cancel(): void {
        const path = root.path
        root.path = ""
        ScreenService.edited(path, false)
    }

    function keep(): void {
        const path = root.path
        // A text being written is kept with the rest.
        root._view?.commitText()
        if (root.shapes.length > 0 && !(root._view?.save(path) ?? false)) {
            ScreenService.failed(Translation.tr("The still could not be written") + ": " + path)
            root.path = ""
            return
        }
        root.path = ""
        ScreenService.edited(path, true)
    }

    // ── What it draws ─────────────────────────────────────────────────────────
    // Its window is not the module's: shell.qml puts `view` in a ScreenOverlay, on the focused monitor.
    // The view made, once its window is: keep() reaches it.
    property var _view: null
    property Component view: Component {
        Item {
            id: win

            // For its window: shown, with the keyboard, while a still is edited.
            readonly property bool shown: root.opened
            readonly property bool wantsKeyboard: root.opened

            // For the module's keep(): the text being written, and the drawing over the still, written.
            function commitText(): void { editor.commitText() }
            function save(path: string): bool { return canvas.save(path) }
            // Made as the editor opens (ScreenOverlay), the still already named: loaded here, as a later
            // path is by onPathChanged.
            Component.onCompleted: {
                root._view = win
                editor.load()
            }
            Component.onDestruction: if (root._view === win) root._view = null

            Rectangle {
                anchors.fill: parent
                color: Qt.rgba(0, 0, 0, 0.55)
            }

            FocusScope {
                id: editor
                anchors.fill: parent
                focus: true

                // The still's own size, once read.
                readonly property real naturalWidth: still.implicitWidth
                readonly property real naturalHeight: still.implicitHeight
                readonly property real fit: naturalWidth > 0
                    ? Math.min(1, (width - 80) / naturalWidth, (height - bar.height - 100) / naturalHeight) : 1

                Image {
                    id: still
                    visible: false
                    source: root.path !== "" ? "file://" + root.path : ""
                    cache: false
                }

                Connections {
                    target: root
                    function onPathChanged(): void { editor.load() }
                    function onShapesChanged(): void { canvas.requestPaint() }
                    function onDrawingChanged(): void { canvas.requestPaint() }
                }

                function load(): void {
                    if (root.path !== "") {
                        canvas.loadImage("file://" + root.path)
                        editor.forceActiveFocus()
                    }
                }

                function commitText(): void {
                    if (!textInput.visible)
                        return
                    if (textInput.text.trim() !== "")
                        root.add({ "kind": "text", "color": String(root.colour), "size": textInput.font.pixelSize,
                                   "x": textInput.x, "y": textInput.y, "text": textInput.text })
                    textInput.visible = false
                    textInput.text = ""
                    editor.forceActiveFocus()
                }

                Keys.onPressed: event => {
                    const ctrl = event.modifiers & Qt.ControlModifier
                    if (event.key === Qt.Key_Escape) root.cancel()
                    else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || (ctrl && event.key === Qt.Key_S)) root.keep()
                    else if (ctrl && (event.key === Qt.Key_Y || (event.key === Qt.Key_Z && (event.modifiers & Qt.ShiftModifier)))) root.redo()
                    else if (ctrl && event.key === Qt.Key_Z) root.undo()
                    else if (event.key >= Qt.Key_1 && event.key <= Qt.Key_7) root.tool = root.tools[event.key - Qt.Key_1].id
                    else return
                    event.accepted = true
                }

                // A click on the dim around the still does nothing: only the bar closes.
                MouseArea { anchors.fill: parent }

                Item {
                    id: frame
                    anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; bottom: bar.top; bottomMargin: 16 }
                    width: parent.width

                    Canvas {
                        id: canvas
                        width: editor.naturalWidth
                        height: editor.naturalHeight
                        anchors.centerIn: parent
                        scale: editor.fit
                        renderStrategy: Canvas.Immediate

                        onImageLoaded: requestPaint()

                        function arrow(ctx, x1, y1, x2, y2, w): void {
                            const a = Math.atan2(y2 - y1, x2 - x1), head = Math.max(12, w * 4)
                            ctx.beginPath()
                            ctx.moveTo(x1, y1)
                            ctx.lineTo(x2 - Math.cos(a) * head * 0.6, y2 - Math.sin(a) * head * 0.6)
                            ctx.stroke()
                            ctx.beginPath()
                            ctx.moveTo(x2, y2)
                            ctx.lineTo(x2 - head * Math.cos(a - 0.45), y2 - head * Math.sin(a - 0.45))
                            ctx.lineTo(x2 - head * Math.cos(a + 0.45), y2 - head * Math.sin(a + 0.45))
                            ctx.closePath()
                            ctx.fill()
                        }

                        // What is under the rectangle, in blocks of one colour each: taken from what is painted
                        // so far, so that what was drawn before is hidden too.
                        function pixelate(ctx, x1, y1, x2, y2): void {
                            const x = Math.max(0, Math.round(Math.min(x1, x2))), y = Math.max(0, Math.round(Math.min(y1, y2)))
                            const w = Math.min(width - x, Math.round(Math.abs(x2 - x1))), h = Math.min(height - y, Math.round(Math.abs(y2 - y1)))
                            if (w < 2 || h < 2)
                                return
                            const block = Math.max(8, Math.round(Math.min(w, h) / 12))
                            const img = ctx.getImageData(x, y, w, h)
                            const d = img.data
                            for (let by = 0; by < h; by += block) {
                                for (let bx = 0; bx < w; bx += block) {
                                    const bw = Math.min(block, w - bx), bh = Math.min(block, h - by)
                                    let r = 0, g = 0, b = 0, n = 0
                                    for (let sy = by; sy < by + bh; sy += 3)
                                        for (let sx = bx; sx < bx + bw; sx += 3) {
                                            const i = (sy * w + sx) * 4
                                            r += d[i]; g += d[i + 1]; b += d[i + 2]; n++
                                        }
                                    ctx.fillStyle = Qt.rgba(r / n / 255, g / n / 255, b / n / 255, 1)
                                    ctx.fillRect(x + bx, y + by, bw, bh)
                                }
                            }
                        }

                        function draw(ctx, s, live): void {
                            const p = s.points
                            ctx.save()
                            ctx.strokeStyle = s.color
                            ctx.fillStyle = s.color
                            ctx.lineWidth = s.width
                            ctx.lineCap = "round"
                            ctx.lineJoin = "round"
                            switch (s.kind) {
                            case "pen":
                            case "marker":
                                if (s.kind === "marker") {
                                    ctx.globalAlpha = 0.35
                                    ctx.lineCap = "square"
                                    ctx.lineWidth = s.width * 3
                                }
                                ctx.beginPath()
                                ctx.moveTo(p[0], p[1])
                                for (let i = 2; i < p.length; i += 2)
                                    ctx.lineTo(p[i], p[i + 1])
                                ctx.stroke()
                                break
                            case "arrow":
                                arrow(ctx, p[0], p[1], p[2], p[3], s.width)
                                break
                            case "rect":
                                ctx.strokeRect(Math.min(p[0], p[2]), Math.min(p[1], p[3]), Math.abs(p[2] - p[0]), Math.abs(p[3] - p[1]))
                                break
                            case "ellipse":
                                ctx.beginPath()
                                ctx.ellipse(Math.min(p[0], p[2]), Math.min(p[1], p[3]), Math.abs(p[2] - p[0]), Math.abs(p[3] - p[1]))
                                ctx.stroke()
                                break
                            case "pixelate":
                                if (live) {
                                    ctx.lineWidth = 2
                                    ctx.strokeStyle = "#ffffff"
                                    ctx.setLineDash([6, 4])
                                    ctx.strokeRect(Math.min(p[0], p[2]), Math.min(p[1], p[3]), Math.abs(p[2] - p[0]), Math.abs(p[3] - p[1]))
                                } else {
                                    pixelate(ctx, p[0], p[1], p[2], p[3])
                                }
                                break
                            case "text":
                                ctx.font = "bold " + s.size + "px sans-serif"
                                ctx.textBaseline = "top"
                                ctx.fillText(s.text, s.x, s.y)
                                break
                            }
                            ctx.restore()
                        }

                        onPaint: {
                            const ctx = getContext("2d")
                            ctx.reset()
                            if (root.path === "" || !isImageLoaded("file://" + root.path))
                                return
                            ctx.drawImage("file://" + root.path, 0, 0)
                            for (const s of root.shapes)
                                draw(ctx, s, false)
                            if (root.drawing)
                                draw(ctx, root.drawing, true)
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: root.tool === "text" ? Qt.IBeamCursor : Qt.CrossCursor
                            onPressed: mouse => {
                                if (root.tool === "text") {
                                    editor.commitText()
                                    textInput.x = mouse.x
                                    textInput.y = mouse.y - textInput.font.pixelSize / 2
                                    textInput.visible = true
                                    textInput.forceActiveFocus()
                                    return
                                }
                                editor.commitText()
                                root.drawing = { "kind": root.tool, "color": String(root.colour), "width": root.widths[root.widthIndex],
                                                 "points": [mouse.x, mouse.y, mouse.x, mouse.y] }
                            }
                            onPositionChanged: mouse => {
                                const s = root.drawing
                                if (!s || !pressed)
                                    return
                                const x = Math.max(0, Math.min(canvas.width, mouse.x)), y = Math.max(0, Math.min(canvas.height, mouse.y))
                                const points = s.kind === "pen" || s.kind === "marker"
                                    ? s.points.concat([x, y])
                                    : [s.points[0], s.points[1], x, y]
                                root.drawing = Object.assign({}, s, { "points": points })
                            }
                            onReleased: {
                                const s = root.drawing
                                root.drawing = null
                                if (!s)
                                    return
                                const p = s.points
                                // A click with no drag draws nothing but a dot of the pen.
                                const moved = Math.abs(p[p.length - 2] - p[0]) + Math.abs(p[p.length - 1] - p[1]) > 2
                                if (moved || s.kind === "pen")
                                    root.add(s)
                            }
                        }

                        TextInput {
                            id: textInput
                            visible: false
                            color: root.colour
                            font.family: "sans-serif"
                            font.bold: true
                            font.pixelSize: 14 + root.widths[root.widthIndex] * 3
                            cursorVisible: visible
                            Keys.onPressed: event => {
                                if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                                    editor.commitText()
                                    event.accepted = true
                                } else if (event.key === Qt.Key_Escape) {
                                    textInput.text = ""
                                    textInput.visible = false
                                    editor.forceActiveFocus()
                                    event.accepted = true
                                }
                            }
                        }
                    }

                    // The still's edge.
                    Rectangle {
                        anchors.centerIn: parent
                        width: canvas.width * editor.fit + 2
                        height: canvas.height * editor.fit + 2
                        color: "transparent"
                        border.color: Qt.rgba(1, 1, 1, 0.25)
                        border.width: 1
                    }
                }

                // ── The bar ───────────────────────────────────────────────────────
                component Tool: Rectangle {
                    id: t
                    property string glyph
                    property string tip
                    property bool on: false
                    property bool enabledHere: true
                    signal activated()
                    width: 32; height: 32
                    radius: Theme.rounding.button
                    color: t.on ? Theme.widget.activeBackground : tArea.containsMouse && t.enabledHere ? Theme.widget.hoverBackground : "transparent"
                    opacity: t.enabledHere ? 1 : 0.35
                    Text {
                        anchors.centerIn: parent
                        text: t.glyph
                        color: t.on ? Theme.colors.primary : Theme.widget.textColor
                        font.family: Theme.widget.fontFamily
                        font.pixelSize: Theme.widget.fontSize + 2
                    }
                    MouseArea {
                        id: tArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: t.enabledHere ? Qt.PointingHandCursor : Qt.ArrowCursor
                        onClicked: if (t.enabledHere) t.activated()
                    }
                }

                component Gap: Rectangle {
                    width: 1; height: 22
                    anchors.verticalCenter: parent?.verticalCenter
                    color: Theme.widget.textColorDim
                    opacity: 0.3
                }

                Rectangle {
                    id: bar
                    anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 40 }
                    width: tools.implicitWidth + 20
                    height: 48
                    radius: Theme.rounding.button * 2
                    color: Theme.bubble.background
                    border.color: Qt.rgba(1, 1, 1, 0.08)

                    Row {
                        id: tools
                        anchors.centerIn: parent
                        spacing: 4

                        Repeater {
                            model: root.tools
                            delegate: Tool {
                                required property var modelData
                                required property int index
                                glyph: modelData.glyph
                                tip: modelData.tip
                                on: root.tool === modelData.id
                                onActivated: {
                                    editor.commitText()
                                    root.tool = modelData.id
                                    editor.forceActiveFocus()
                                }
                            }
                        }

                        Gap {}

                        Repeater {
                            model: root.colours
                            delegate: Rectangle {
                                id: swatch
                                required property var modelData
                                anchors.verticalCenter: parent.verticalCenter
                                width: 20; height: 20; radius: 10
                                color: modelData
                                border.width: Qt.colorEqual(root.colour, modelData) ? 3 : 1
                                border.color: Qt.colorEqual(root.colour, modelData) ? Theme.colors.primary : Qt.rgba(1, 1, 1, 0.3)
                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.colour = swatch.modelData
                                }
                            }
                        }

                        Gap {}

                        Repeater {
                            model: root.widths
                            delegate: Tool {
                                id: wt
                                required property int index
                                on: root.widthIndex === index
                                onActivated: root.widthIndex = index
                                Rectangle {
                                    anchors.centerIn: parent
                                    width: 4 + wt.index * 4; height: width; radius: width / 2
                                    color: wt.on ? Theme.colors.primary : Theme.widget.textColor
                                }
                            }
                        }

                        Gap {}

                        Tool { glyph: "󰕌"; tip: "Undo"; enabledHere: root.shapes.length > 0; onActivated: root.undo() }
                        Tool { glyph: "󰑎"; tip: "Redo"; enabledHere: root.undone.length > 0; onActivated: root.redo() }

                        Gap {}

                        Tool { glyph: "󰅖"; tip: "Keep as taken"; onActivated: root.cancel() }
                        Rectangle {
                            anchors.verticalCenter: parent.verticalCenter
                            width: keepRow.implicitWidth + 20
                            height: 32
                            radius: Theme.rounding.button
                            color: keepArea.containsMouse ? Theme.colors.primary : Qt.rgba(Theme.colors.primary.r, Theme.colors.primary.g, Theme.colors.primary.b, 0.8)
                            Row {
                                id: keepRow
                                anchors.centerIn: parent
                                spacing: 6
                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: "󰄬"
                                    color: Theme.bubble.background
                                    font.family: Theme.widget.fontFamily
                                    font.pixelSize: Theme.widget.fontSize
                                }
                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: Translation.tr(ScreenService.copy ? "Save and copy" : "Save")
                                    color: Theme.bubble.background
                                    font.family: Theme.widget.fontFamily
                                    font.pixelSize: Theme.widget.fontSizeSmall
                                    font.bold: true
                                }
                            }
                            MouseArea {
                                id: keepArea
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.keep()
                            }
                        }
                    }
                }
            }
        }
    }
}
