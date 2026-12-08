pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls.Basic as QC

import qs.themes
import qs.services

// FilePicker — files chosen from the host, inside the shell, from the Plugin files (Files): the places
// a person starts from and the files used lately, a directory's entries with its folders first, up and
// into folders, a search by name under the folder shown, and the hidden ones on demand. A click on a file
// chooses it or lets it go; a click on a folder goes into it. While it shows a folder it lists it again
// whenever the Plugin says it changed.
//
// Props: title, acceptLabel (translated here), multiple
// Emits: accepted(paths) with the files chosen, absolute; rejected()
FocusScope {
    id: root

    property string title: "Choose files"
    property string acceptLabel: "Choose"
    property bool multiple: true

    signal accepted(var paths)
    signal rejected()

    // What is shown: a folder, the files used lately, or a search's findings.
    property string mode: "folder"      // "folder" | "recent" | "search"
    property string path: ""
    property string parentPath: ""
    property var entries: []
    property int total: 0
    property bool hidden: false
    property bool busy: false
    property string error: ""
    property var chosen: []             // paths

    readonly property int _page: 200

    function open(path: string): void {
        root.mode = "folder";
        root.path = path;
        root.entries = [];
        root._load(0);
    }

    function _load(offset: int): void {
        root.busy = true;
        root.error = "";
        Files.list(root.path, { "offset": offset, "limit": root._page, "hidden": root.hidden }, v => {
            root.busy = false;
            root.path = v.path;
            root.parentPath = v.parent ?? "";
            root.total = v.total;
            root.entries = offset === 0 ? v.entries : root.entries.concat(v.entries);
        }, why => {
            root.busy = false;
            root.error = why;
        });
    }

    function _recent(): void {
        root.mode = "recent";
        root.busy = true;
        root.error = "";
        Files.recent(v => {
            root.busy = false;
            root.entries = v.entries;
            root.total = v.entries.length;
        }, why => { root.busy = false; root.error = why });
    }

    function _search(pattern: string): void {
        if (pattern.trim() === "")
            return root.open(root.path);
        root.mode = "search";
        root.busy = true;
        root.error = "";
        Files.search(root.path, pattern, v => {
            root.busy = false;
            root.entries = v.entries;
            root.total = v.entries.length;
            if (v.truncated)
                root.error = Translation.tr("Only the first findings are shown: narrow the search");
        }, why => { root.busy = false; root.error = why });
    }

    function _toggle(path: string): void {
        const i = root.chosen.indexOf(path);
        if (i >= 0)
            root.chosen = root.chosen.filter(p => p !== path);
        else
            root.chosen = root.multiple ? root.chosen.concat([path]) : [path];
    }

    function _glyph(e: var): string {
        if (e.outside) return "󰌹";
        if (e.kind === "dir") return "󰉋";
        const t = e.media_type || "";
        if (t.startsWith("image/")) return "󰋩";
        if (t.startsWith("audio/")) return "󰎆";
        if (t.startsWith("video/")) return "󰕧";
        if (t === "application/pdf") return "󰈦";
        if (t.includes("zip") || t.includes("tar") || t.includes("gzip") || t.includes("compressed") || t.includes("xz")) return "󰗄";
        if (t.startsWith("text/")) return "󰈙";
        return "󰈔";
    }

    function _size(bytes: real): string {
        const units = ["B", "kB", "MB", "GB", "TB"];
        let n = bytes, u = 0;
        while (n >= 1000 && u < units.length - 1) { n /= 1000; u++ }
        return (u === 0 ? n : n.toFixed(n < 10 ? 1 : 0)) + " " + units[u];
    }

    // Watched while shown: the folder changes, it is listed again.
    Component.onCompleted: {
        Files.watching = true;
        if (root.path === "")
            root.open(Files.places.length > 0 ? Files.places[0].path : "");
    }
    Component.onDestruction: Files.watching = false
    Connections {
        target: Files
        function onChanged(path: string): void {
            if (root.mode === "folder" && path === root.path)
                root._load(0);
        }
        function onPlacesChanged(): void {
            if (root.path === "" && Files.places.length > 0)
                root.open(Files.places[0].path);
        }
    }

    Keys.onPressed: event => {
        if (event.key === Qt.Key_Backspace && !search.activeFocus && root.parentPath !== "") {
            root.open(root.parentPath);
            event.accepted = true;
        }
    }

    // A small button, as the manager draws them.
    component Pill: Rectangle {
        id: pill
        property string glyph: ""
        property string text: ""
        property bool on: false
        signal clicked()
        implicitWidth: Math.max(28, pillRow.implicitWidth + (pill.text !== "" ? 20 : 12))
        implicitHeight: 26
        radius: Theme.rounding.button
        opacity: pill.enabled ? 1 : 0.45
        color: pill.on ? Qt.rgba(Theme.colors.primary.r, Theme.colors.primary.g, Theme.colors.primary.b, pillHover.containsMouse ? 0.28 : 0.18)
             : pillHover.containsMouse ? Theme.widget.hoverBackground : Theme.widget.subtleBackground
        Row {
            id: pillRow
            anchors.centerIn: parent
            spacing: 6
            Text {
                visible: pill.glyph !== ""
                text: pill.glyph
                color: pill.on ? Theme.colors.primary : Theme.widget.textColor
                font.family: Theme.widget.fontFamily
                font.pixelSize: Theme.widget.fontSize
            }
            Text {
                visible: pill.text !== ""
                text: Translation.tr(pill.text)
                color: pill.on ? Theme.colors.primary : Theme.widget.textColor
                font.family: Theme.widget.fontFamily
                font.pixelSize: Theme.widget.fontSizeSmall
            }
        }
        MouseArea {
            id: pillHover
            anchors.fill: parent
            hoverEnabled: true
            enabled: pill.enabled
            cursorShape: Qt.PointingHandCursor
            onClicked: pill.clicked()
        }
    }

    // ── Title ─────────────────────────────────────────────────────────────────
    Text {
        id: heading
        anchors { top: parent.top; left: parent.left }
        text: Translation.tr(root.title)
        color: Theme.widget.textColor
        font.family: Theme.widget.fontFamily
        font.pixelSize: Theme.widget.fontSize
        font.bold: true
    }

    // ── The places ────────────────────────────────────────────────────────────
    Flow {
        id: places
        anchors { top: heading.bottom; topMargin: 10; left: parent.left; right: parent.right }
        spacing: 6
        Repeater {
            model: Files.places.filter(p => p.id !== "root" || Files.places.length < 8)
            delegate: Pill {
                required property var modelData
                glyph: ({ "home": "󰋜", "desktop": "󰍹", "documents": "󰈙", "downloads": "󰇚", "music": "󰎆",
                          "pictures": "󰋩", "videos": "󰕧", "bookmark": "󰃀", "root": "󰉋" })[modelData.id] ?? "󰉋"
                text: modelData.name
                on: root.mode === "folder" && root.path === modelData.path
                onClicked: root.open(modelData.path)
            }
        }
        Pill {
            glyph: "󰋚"
            text: "Recent"
            on: root.mode === "recent"
            onClicked: root._recent()
        }
    }

    // ── Where, up, the search ─────────────────────────────────────────────────
    Row {
        id: bar
        anchors { top: places.bottom; topMargin: 10; left: parent.left; right: parent.right }
        spacing: 6
        Pill {
            id: up
            glyph: "󰁝"
            enabled: root.mode !== "folder" || root.parentPath !== ""
            onClicked: root.mode === "folder" ? root.open(root.parentPath) : root.open(root.path)
        }
        Text {
            width: bar.width - up.width - searchBox.width - hiddenPill.width - bar.spacing * 3
            anchors.verticalCenter: parent.verticalCenter
            text: root.mode === "recent" ? Translation.tr("Used lately")
                : root.mode === "search" ? Translation.tr("Found under") + " " + root.path
                : root.path
            elide: Text.ElideMiddle
            color: Theme.widget.textColorDim
            font.family: Theme.widget.fontFamily
            font.pixelSize: Theme.widget.fontSizeSmall
        }
        Rectangle {
            id: searchBox
            width: 170; height: 26
            radius: Theme.rounding.button
            color: Theme.widget.subtleBackground
            TextInput {
                id: search
                anchors { fill: parent; leftMargin: 8; rightMargin: 8 }
                verticalAlignment: TextInput.AlignVCenter
                color: Theme.widget.textColor
                font.family: Theme.widget.fontFamily
                font.pixelSize: Theme.widget.fontSizeSmall
                clip: true
                onAccepted: root._search(text)
                Text {
                    visible: search.text === "" && !search.activeFocus
                    anchors.verticalCenter: parent.verticalCenter
                    text: "󰍉  " + Translation.tr("Search here")
                    color: Theme.widget.textColorDim
                    font: search.font
                }
            }
        }
        Pill {
            id: hiddenPill
            glyph: root.hidden ? "󰈈" : "󰈉"
            on: root.hidden
            onClicked: { root.hidden = !root.hidden; if (root.mode === "folder") root._load(0) }
        }
    }

    // ── The entries ───────────────────────────────────────────────────────────
    Rectangle {
        anchors { top: bar.bottom; topMargin: 10; left: parent.left; right: parent.right; bottom: footer.top; bottomMargin: 10 }
        radius: Theme.rounding.button
        color: Theme.widget.subtleBackground

        ListView {
            id: view
            anchors { fill: parent; margins: 4 }
            clip: true
            model: root.entries
            boundsBehavior: Flickable.StopAtBounds
            QC.ScrollBar.vertical: QC.ScrollBar { policy: QC.ScrollBar.AsNeeded }

            delegate: Rectangle {
                id: row
                required property var modelData
                readonly property bool _chosen: root.chosen.includes(modelData.path)
                readonly property bool _dir: modelData.kind === "dir" && !modelData.outside
                width: view.width
                height: 30
                radius: Theme.rounding.button
                color: row._chosen ? Qt.rgba(Theme.colors.primary.r, Theme.colors.primary.g, Theme.colors.primary.b, 0.18)
                     : rowHover.containsMouse ? Theme.widget.hoverBackground : "transparent"

                Text {
                    id: mark
                    anchors { left: parent.left; leftMargin: 8; verticalCenter: parent.verticalCenter }
                    width: 18
                    text: row._dir ? "" : row._chosen ? "󰄲" : "󰄱"
                    color: row._chosen ? Theme.colors.primary : Theme.widget.textColorDim
                    font.family: Theme.widget.fontFamily
                    font.pixelSize: Theme.widget.fontSize
                }
                Text {
                    id: glyph
                    anchors { left: mark.right; leftMargin: 4; verticalCenter: parent.verticalCenter }
                    width: 20
                    text: root._glyph(row.modelData)
                    color: row._dir ? Theme.colors.primary : Theme.widget.textColorDim
                    font.family: Theme.widget.fontFamily
                    font.pixelSize: Theme.widget.fontSize
                }
                Text {
                    anchors { left: glyph.right; leftMargin: 6; right: info.left; rightMargin: 10; verticalCenter: parent.verticalCenter }
                    text: root.mode === "folder" ? row.modelData.name : row.modelData.path
                    elide: root.mode === "folder" ? Text.ElideRight : Text.ElideLeft
                    color: row.modelData.outside ? Theme.widget.textColorDim : Theme.widget.textColor
                    font.family: Theme.widget.fontFamily
                    font.pixelSize: Theme.widget.fontSize
                }
                Text {
                    id: info
                    anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
                    text: row.modelData.kind === "file" ? root._size(row.modelData.size)
                        : row.modelData.outside ? Translation.tr("outside") : ""
                    color: Theme.widget.textColorDim
                    font.family: Theme.widget.fontFamily
                    font.pixelSize: Theme.widget.fontSizeSmall
                }
                MouseArea {
                    id: rowHover
                    anchors.fill: parent
                    hoverEnabled: true
                    enabled: !row.modelData.outside
                    cursorShape: Qt.PointingHandCursor
                    onClicked: row._dir ? root.open(row.modelData.path) : root._toggle(row.modelData.path)
                }
            }

            footer: Item {
                width: view.width
                height: more.visible ? 40 : 0
                Pill {
                    id: more
                    anchors.centerIn: parent
                    visible: root.mode === "folder" && root.entries.length < root.total
                    text: Translation.tr("Show more") + " · " + (root.total - root.entries.length)
                    onClicked: root._load(root.entries.length)
                }
            }
        }

        Text {
            anchors.centerIn: parent
            visible: !root.busy && root.entries.length === 0
            text: root.error !== "" ? root.error
                : !Files.available ? Translation.tr("The files Plugin does not answer")
                : root.mode === "search" ? Translation.tr("Nothing found")
                : Translation.tr("Empty folder")
            color: root.error !== "" ? Theme.widget.colorCritical : Theme.widget.textColorDim
            font.family: Theme.widget.fontFamily
            font.pixelSize: Theme.widget.fontSize
        }
    }

    // ── Chosen, and the answer ────────────────────────────────────────────────
    Item {
        id: footer
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
        height: 30
        Text {
            anchors { left: parent.left; verticalCenter: parent.verticalCenter }
            text: root.chosen.length === 0 ? Translation.tr("Click the files to choose them")
                : root.chosen.length === 1 ? root.chosen[0].substring(root.chosen[0].lastIndexOf("/") + 1)
                : root.chosen.length + " " + Translation.tr("files chosen")
            color: Theme.widget.textColorDim
            font.family: Theme.widget.fontFamily
            font.pixelSize: Theme.widget.fontSizeSmall
            elide: Text.ElideMiddle
            width: parent.width - answers.width - 12
        }
        Row {
            id: answers
            anchors { right: parent.right; verticalCenter: parent.verticalCenter }
            spacing: 6
            Pill {
                glyph: "󰅖"
                text: "Cancel"
                onClicked: root.rejected()
            }
            Pill {
                glyph: "󰒊"
                text: root.acceptLabel
                on: true
                enabled: root.chosen.length > 0
                onClicked: root.accepted(root.chosen)
            }
        }
    }
}
