pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls.Basic as QC

import qs.themes
import qs.services
import qs.widgets

// ClipboardPanel — the clipboard's history in the middle of the screen (ClipboardMenu, contentId
// "clipboard"): a search over what was copied, the entries newest first with the pinned ones on top, and
// the chosen one whole beside them — a text as it is, an image as it looks.
//
//   ↑ ↓          choose          Enter        put it back on the clipboard, and close
//   Ctrl+P       pin, unpin      Delete       forget it
//   Ctrl+Delete  forget all but the pinned    Esc          close
//
// Below: pause the history, and why there is none where the Plugin follows no clipboard. Everything comes
// from ClipboardService, from the Plugin clipboard.
FocusScope {
    id: root

    // Done here (a choice made, an action that leaves): whoever shows it closes it.
    signal done()
    focus: true

    readonly property real preferredWidth: 880
    readonly property real preferredHeight: 560

    // The entries the search keeps, the pinned first.
    readonly property var results: {
        const q = search.text.trim().toLowerCase()
        const kept = ClipboardService.entries.filter(e => q === ""
            || (e.kind === "text" ? (e.preview ?? "").toLowerCase().includes(q) : ("image " + e.mime).includes(q)))
        return kept.filter(e => e.pinned).concat(kept.filter(e => !e.pinned))
    }
    readonly property var current: list.currentIndex >= 0 && list.currentIndex < results.length ? results[list.currentIndex] : null

    // The chosen entry whole, asked when it changes.
    property var _whole: null
    onCurrentChanged: {
        const id = root.current ? root.current.id : -1
        if (root._whole && root._whole.id === id)
            return
        root._whole = null
        if (id >= 0)
            ClipboardService.entry(id, v => { if (root.current && v && v.id === root.current.id) root._whole = v })
    }

    function _copy(e: var): void {
        if (!e) return
        ClipboardService.copy(e.id)
        root.done()
    }

    function _ago(at: real): string {
        const s = Math.max(0, Math.round((Date.now() - at) / 1000))
        if (s < 60) return Translation.tr("now")
        if (s < 3600) return Math.floor(s / 60) + " min"
        if (s < 86400) return Math.floor(s / 3600) + " h"
        return Qt.formatDate(new Date(at), "d MMM")
    }

    function _size(b: int): string {
        return b < 1024 ? b + " B" : b < 1048576 ? (b / 1024).toFixed(1) + " KiB" : (b / 1048576).toFixed(1) + " MiB"
    }

    // ── Search ────────────────────────────────────────────────────────────────
    Rectangle {
        id: field
        anchors { top: parent.top; left: parent.left; right: parent.right }
        height: Theme.launcher.searchHeight
        radius: height / 2
        color: Theme.launcher.searchBackground
        border.color: search.activeFocus ? Theme.colors.primary : "transparent"
        border.width: 1

        Text {
            id: glyph
            anchors { left: parent.left; leftMargin: 16; verticalCenter: parent.verticalCenter }
            text: "󰅍"
            color: Theme.widget.textColorDim
            font.family: Theme.widget.fontFamily
            font.pixelSize: Theme.widget.fontSizeLarge
        }

        TextInput {
            id: search
            anchors { left: glyph.right; leftMargin: 10; right: parent.right; rightMargin: 16; verticalCenter: parent.verticalCenter }
            focus: true
            clip: true
            color: Theme.widget.textColor
            selectionColor: Theme.widget.activeBackground
            font.family: Theme.widget.fontFamily
            font.pixelSize: Theme.widget.fontSizeLarge

            onTextChanged: list.currentIndex = 0

            Keys.onPressed: event => {
                const ctrl = event.modifiers & Qt.ControlModifier
                switch (event.key) {
                case Qt.Key_Up: list.decrementCurrentIndex(); break
                case Qt.Key_Down: list.incrementCurrentIndex(); break
                case Qt.Key_Return:
                case Qt.Key_Enter: root._copy(root.current); break
                case Qt.Key_Delete:
                    if (ctrl) ClipboardService.clear(false)
                    else if (root.current) ClipboardService.remove(root.current.id)
                    break
                case Qt.Key_P:
                    if (!ctrl) return
                    if (root.current) ClipboardService.pin(root.current.id, !root.current.pinned)
                    break
                case Qt.Key_Escape: root.done(); break
                default: return
                }
                event.accepted = true
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                visible: search.text === ""
                text: Translation.tr("Search what was copied")
                color: Theme.widget.textColorDim
                font: search.font
            }
        }
    }

    // ── The entries ───────────────────────────────────────────────────────────
    ListView {
        id: list
        anchors { top: field.bottom; topMargin: 14; left: parent.left; bottom: actions.top; bottomMargin: 10 }
        width: 380
        clip: true
        model: root.results
        spacing: 2
        currentIndex: 0
        boundsBehavior: Flickable.StopAtBounds
        highlightMoveDuration: Theme.animation.duration
        highlight: Rectangle { radius: Theme.rounding.button * 2; color: Theme.widget.activeBackground }
        QC.ScrollBar.vertical: QC.ScrollBar {}

        delegate: Item {
            id: row
            required property var modelData
            required property int index
            width: list.width - 8
            height: 44

            Text {
                id: kindGlyph
                anchors { left: parent.left; leftMargin: 10; verticalCenter: parent.verticalCenter }
                width: 22
                text: row.modelData.kind === "image" ? "󰋩" : row.modelData.lines > 1 ? "󰦨" : "󰉿"
                color: Theme.colors.primary
                font.family: Theme.widget.fontFamily
                font.pixelSize: Theme.widget.fontSize
            }
            Column {
                anchors { left: kindGlyph.right; leftMargin: 8; right: pinGlyph.left; rightMargin: 6; verticalCenter: parent.verticalCenter }
                spacing: 2
                Text {
                    width: parent.width
                    elide: Text.ElideRight
                    maximumLineCount: 1
                    text: row.modelData.kind === "image"
                        ? Translation.tr("Image") + (row.modelData.width ? " " + row.modelData.width + "×" + row.modelData.height : "")
                        : (row.modelData.preview ?? "").replace(/\s+/g, " ")
                    color: Theme.widget.textColor
                    font.family: Theme.widget.fontFamily
                    font.pixelSize: Theme.widget.fontSizeSmall
                }
                Text {
                    text: root._ago(row.modelData.at) + " · " + (row.modelData.kind === "text" && row.modelData.lines > 1
                        ? row.modelData.lines + " " + Translation.tr("lines") : root._size(row.modelData.bytes))
                    color: Theme.widget.textColorDim
                    font.family: Theme.widget.fontFamily
                    font.pixelSize: Theme.widget.fontSizeSmall - 1
                }
            }
            Text {
                id: pinGlyph
                anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
                text: "󰐃"
                visible: row.modelData.pinned
                color: Theme.colors.primary
                font.family: Theme.widget.fontFamily
                font.pixelSize: Theme.widget.fontSizeSmall
            }
            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.LeftButton | Qt.MiddleButton
                onClicked: mouse => {
                    if (mouse.button === Qt.MiddleButton) ClipboardService.remove(row.modelData.id)
                    else list.currentIndex = row.index
                }
                onDoubleClicked: root._copy(row.modelData)
            }
        }

        Text {
            anchors.centerIn: parent
            visible: root.results.length === 0
            width: parent.width - 40
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            text: !ClipboardService.ready ? Translation.tr("The clipboard's history is not reachable")
                : !ClipboardService.available ? ClipboardService.unavailable
                : search.text !== "" ? Translation.tr("Nothing copied matches")
                : Translation.tr("Nothing copied yet")
            color: Theme.widget.textColorDim
            font.family: Theme.widget.fontFamily
            font.pixelSize: Theme.widget.fontSizeSmall
        }
    }

    // ── The chosen one, whole ─────────────────────────────────────────────────
    Rectangle {
        id: preview
        anchors { top: list.top; bottom: list.bottom; left: list.right; leftMargin: 14; right: parent.right }
        radius: Theme.rounding.button * 2
        color: Theme.launcher.searchBackground

        QC.ScrollView {
            anchors.fill: parent
            anchors.margins: 12
            visible: root.current !== null && root.current.kind === "text"
            clip: true
            TextEdit {
                width: preview.width - 24
                readOnly: true
                selectByMouse: true
                wrapMode: TextEdit.WrapAnywhere
                text: root._whole && root._whole.text !== undefined ? root._whole.text : (root.current ? root.current.preview ?? "" : "")
                color: Theme.widget.textColor
                selectionColor: Theme.widget.activeBackground
                font.family: Theme.widget.fontFamily
                font.pixelSize: Theme.widget.fontSizeSmall
            }
        }
        Image {
            anchors.fill: parent
            anchors.margins: 12
            visible: root.current !== null && root.current.kind === "image"
            fillMode: Image.PreserveAspectFit
            asynchronous: true
            source: root._whole && root._whole.data ? "data:" + root._whole.mime + ";base64," + root._whole.data : ""
        }
    }

    // ── Footer ────────────────────────────────────────────────────────────────
    Item {
        id: actions
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
        height: 30

        Row {
            anchors { left: parent.left; verticalCenter: parent.verticalCenter }
            spacing: 6
            PillButton {
                glyph: ClipboardService.paused ? "󰏤" : "󰐊"
                text: ClipboardService.paused ? "Paused" : "Keeping"
                on: ClipboardService.paused
                onClicked: ClipboardService.pause(!ClipboardService.paused)
            }
            PillButton {
                glyph: "󰐃"
                text: root.current && root.current.pinned ? "Unpin" : "Pin"
                enabled: root.current !== null
                onClicked: ClipboardService.pin(root.current.id, !root.current.pinned)
            }
            PillButton {
                glyph: "󰆴"
                text: "Clear"
                enabled: ClipboardService.entries.some(e => !e.pinned)
                onClicked: ClipboardService.clear(false)
            }
        }
        Text {
            anchors { right: parent.right; verticalCenter: parent.verticalCenter }
            text: ClipboardService.lastError !== "" ? "󰀨  " + ClipboardService.lastError
                : Translation.tr("Enter copies · Ctrl+P pins · Del forgets")
            color: ClipboardService.lastError !== "" ? Theme.widget.colorCritical : Theme.widget.textColorDim
            font.family: Theme.widget.fontFamily
            font.pixelSize: Theme.widget.fontSizeSmall - 1
        }
    }
}
