pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls.Basic as QC

import qs.themes
import qs.services
import qs.widgets

// ContainersPanel — the host's containers, in the middle of the screen (ContainersMenu, contentId
// "containers"), in two views:
//
//   Containers  the running first, then the rest, searched: a click opens one to its output, its record and
//               what can be done to it; start and stop a click away
//   Images      every image, the largest first: remove one; pull one by its reference
//
// Above both, the engine — Docker or Podman, its version, whether it runs as root — or why none answers.
// Everything comes from ContainersService, from the Plugin containers; while the panel is open the lists
// flow. Tab and Shift+Tab turn the view; Esc empties the search, then closes.
FocusScope {
    id: root

    // Done here (a choice made, an action that leaves): whoever shows it closes it.
    signal done()
    focus: true

    readonly property real preferredWidth: 800
    readonly property real preferredHeight: 660

    readonly property var st: ContainersService.status
    property string _open: ""

    readonly property var _containers: {
        const q = search.text.trim().toLowerCase()
        const rank = s => s === "running" ? 0 : s === "paused" || s === "restarting" ? 1 : 2
        return ContainersService.containers
            .filter(c => q === "" || c.name.toLowerCase().includes(q) || c.image.toLowerCase().includes(q))
            .sort((a, b) => rank(a.state) - rank(b.state) || b.created - a.created)
    }
    readonly property var _images: {
        const q = search.text.trim().toLowerCase()
        return ContainersService.images
            .filter(i => q === "" || (i.tags ?? []).some(t => t.toLowerCase().includes(q)) || i.id.includes(q))
            .sort((a, b) => b.size - a.size)
    }

    readonly property var _views: [
        { "id": "containers", "icon": "󰡨", "label": "Containers", "count": root.st ? root.st.running : 0 },
        { "id": "images", "icon": "󰏗", "label": "Images", "count": root.st ? root.st.images : 0 }
    ]

    Component.onCompleted: {
        ContainersService.wanted = true
        search.input.forceActiveFocus()
    }
    Component.onDestruction: ContainersService.wanted = false

    Keys.onPressed: event => {
        if (event.key === Qt.Key_Tab) ContainersMenu.view = tabs.turned(1)
        else if (event.key === Qt.Key_Backtab) ContainersMenu.view = tabs.turned(-1)
        else if (event.key === Qt.Key_Escape) root.done()
        else return
        event.accepted = true
    }

    ViewTabs {
        id: tabs
        anchors { top: parent.top; horizontalCenter: parent.horizontalCenter }
        views: root._views
        current: ContainersMenu.view
        onChosen: id => ContainersMenu.view = id
    }

    Column {
        id: tools
        anchors { top: tabs.bottom; topMargin: 12; left: parent.left; right: parent.right }
        spacing: 8

        // The engine.
        Text {
            width: parent.width
            text: !root.st ? Translation.tr("Looking for an engine…")
                : !root.st.reachable ? "󰀦  " + Translation.tr("No engine answers") + (root.st.reason ? ": " + root.st.reason : "")
                : "󰡨  " + root.st.engine + " " + root.st.version + (root.st.rootless ? "  ·  " + Translation.tr("rootless") : "  ·  " + Translation.tr("as root"))
                  + "  ·  " + root.st.running + " " + Translation.tr("running") + ", " + root.st.paused + " " + Translation.tr("paused") + ", "
                  + root.st.stopped + " " + Translation.tr("stopped")
            color: root.st && !root.st.reachable ? Theme.widget.colorWarn : Theme.widget.textColorDim
            font.family: Theme.widget.fontFamily
            font.pixelSize: Theme.widget.fontSizeSmall
            elide: Text.ElideRight
        }

        Row {
            width: parent.width
            spacing: 6
            SearchBox {
                id: search
                width: ContainersMenu.view === "images" ? (parent.width - pull.width - parent.spacing) / 2 : parent.width
                hint: ContainersMenu.view === "images" ? "Search an image" : "Search a container or its image"
            }
            Row {
                id: pull
                visible: ContainersMenu.view === "images"
                width: (parent.width - parent.spacing) / 2
                spacing: 6
                Field {
                    id: reference
                    width: parent.width - pullButton.width - parent.spacing
                    hint: Translation.tr("An image to pull: alpine:latest")
                    onAccepted: pullButton.clicked()
                }
                PillButton {
                    id: pullButton
                    anchors.verticalCenter: parent.verticalCenter
                    glyph: "󰇚"
                    text: ContainersService.busy.startsWith("pull:") ? "Pulling…" : "Pull"
                    enabled: reference.text.trim() !== "" && !ContainersService.busy.startsWith("pull:")
                    onClicked: {
                        ContainersService.pull(reference.text.trim())
                        reference.text = ""
                    }
                }
            }
        }

        Banner {
            width: parent.width
            level: ContainersService.lastError !== "" ? 2 : 0
            glyph: level === 2 ? "󰀨" : "󰄬"
            text: ContainersService.lastError || ContainersService.lastDone
        }
    }

    QC.ScrollView {
        id: scroll
        anchors { top: tools.bottom; topMargin: 10; left: parent.left; right: parent.right; bottom: parent.bottom }
        clip: true
        QC.ScrollBar.horizontal.policy: QC.ScrollBar.AlwaysOff

        Column {
            id: list
            width: scroll.availableWidth
            spacing: 2

            Repeater {
                model: ContainersMenu.view === "containers" ? root._containers : []
                delegate: ContainerRow {
                    required property var modelData
                    width: list.width - 10
                    container: modelData
                    expanded: root._open === modelData.id
                    onToggled: root._open = expanded ? "" : modelData.id
                }
            }
            Repeater {
                model: ContainersMenu.view === "images" ? root._images : []
                delegate: ImageRow {
                    required property var modelData
                    width: list.width - 10
                    image: modelData
                }
            }
            Text {
                visible: root.st && root.st.reachable
                    && (ContainersMenu.view === "containers" ? root._containers.length === 0 : root._images.length === 0)
                width: list.width
                horizontalAlignment: Text.AlignHCenter
                topPadding: 40
                text: search.text !== "" ? Translation.tr("Nothing matches")
                    : ContainersMenu.view === "containers" ? Translation.tr("No container") : Translation.tr("No image")
                color: Theme.widget.textColorDim
                font.family: Theme.widget.fontFamily
                font.pixelSize: Theme.widget.fontSize
            }
        }
    }
}
