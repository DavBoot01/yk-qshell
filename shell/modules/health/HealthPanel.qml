pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls.Basic as QC

import qs.themes
import qs.services
import qs.widgets

// HealthPanel — the host's services and its journal, in the middle of the screen (HealthMenu, contentId
// "health"), in two views:
//
//   Services  the system's services, or the account's own: what failed first, then every one, searched and
//             filtered by running or failed; a click opens one to what systemd says of it and to what can
//             be done — start, stop, restart, reload, start at boot or not, forget a failure, its journal
//   Journal   the journal newest first, by urgency, by boot, by unit and by text, following what is
//             written while Live is on; a click opens an entry; older entries a page at a time
//
// Everything comes from HealthService, from the Plugins services and logs. A change of a system service may
// have polkit ask for the password, in its own window. Tab and Shift+Tab, or 1 and 2, turn the view; Esc
// empties a search, then closes.
FocusScope {
    id: root

    // Done here (a choice made, an action that leaves): whoever shows it closes it.
    signal done()
    focus: true

    readonly property real preferredWidth: 860
    readonly property real preferredHeight: 700

    property string _filter: "all"
    property string _open: ""

    readonly property var _services: {
        const q = search.text.trim().toLowerCase()
        return HealthService.services.filter(u =>
            (root._filter === "all" || root._filter === "running" && u.active_state === "active" || root._filter === "failed" && u.active_state === "failed")
            && (q === "" || u.name.toLowerCase().includes(q) || (u.description ?? "").toLowerCase().includes(q)))
            .sort((a, b) => (b.active_state === "failed") - (a.active_state === "failed") || a.name.localeCompare(b.name))
    }

    readonly property var _views: [
        { "id": "services", "icon": "󰒓", "label": "Services", "count": HealthService.failed.length, "alert": HealthService.failed.length > 0 },
        { "id": "logs", "icon": "󰌱", "label": "Journal", "count": 0 }
    ]

    Component.onCompleted: {
        HealthService.servicesWanted = HealthMenu.view === "services"
        HealthService.logsWanted = HealthMenu.view === "logs"
        root._sync()
        search.input.forceActiveFocus()
    }
    Component.onDestruction: {
        HealthService.servicesWanted = false
        HealthService.logsWanted = false
    }
    Connections {
        target: HealthMenu
        function onViewChanged(): void {
            HealthService.servicesWanted = HealthMenu.view === "services"
            HealthService.logsWanted = HealthMenu.view === "logs"
        }
    }

    Keys.onPressed: event => {
        if (event.key === Qt.Key_Tab) HealthMenu.view = tabs.turned(1)
        else if (event.key === Qt.Key_Backtab) HealthMenu.view = tabs.turned(-1)
        else if ((event.key === Qt.Key_1 || event.key === Qt.Key_2) && event.modifiers & Qt.AltModifier)
            HealthMenu.view = root._views[event.key - Qt.Key_1].id
        else if (event.key === Qt.Key_Escape) root.done()
        else return
        event.accepted = true
    }

    ViewTabs {
        id: tabs
        anchors { top: parent.top; horizontalCenter: parent.horizontalCenter }
        views: root._views
        current: HealthMenu.view
        onChosen: id => HealthMenu.view = id
    }

    // ── The filters of the view ───────────────────────────────────────────────
    Column {
        id: tools
        anchors { top: tabs.bottom; topMargin: 12; left: parent.left; right: parent.right }
        spacing: 8

        Row {
            width: parent.width
            spacing: 6
            SearchBox {
                id: search
                width: parent.width - (HealthMenu.view === "services" ? serviceFilters.width : live.width) - parent.spacing
                hint: HealthMenu.view === "services" ? "Search a service" : "Search the messages"
                onTextChanged: if (HealthMenu.view === "logs") HealthService.grep = text
            }
            Row {
                id: serviceFilters
                visible: HealthMenu.view === "services"
                anchors.verticalCenter: parent.verticalCenter
                spacing: 4
                PillButton { text: "System"; on: HealthService.scope === "system"; onClicked: HealthService.scope = "system" }
                PillButton { text: "Mine"; on: HealthService.scope === "user"; onClicked: HealthService.scope = "user" }
                Item { width: 8; height: 1 }
                Repeater {
                    model: [{ "k": "all", "t": "All" }, { "k": "running", "t": "Running" }, { "k": "failed", "t": "Failed" }]
                    delegate: PillButton {
                        required property var modelData
                        text: modelData.t
                        on: root._filter === modelData.k
                        onClicked: root._filter = modelData.k
                    }
                }
            }
            PillButton {
                id: live
                visible: HealthMenu.view === "logs"
                anchors.verticalCenter: parent.verticalCenter
                glyph: HealthService.live ? "󰐊" : "󰏤"
                text: "Live"
                on: HealthService.live
                enabled: HealthService.boot !== "previous"
                onClicked: HealthService.live = !HealthService.live
            }
        }

        Flow {
            visible: HealthMenu.view === "logs"
            width: parent.width
            spacing: 4
            Repeater {
                model: [{ "k": -1, "t": "All" }, { "k": 6, "t": "Info" }, { "k": 5, "t": "Notices" }, { "k": 4, "t": "Warnings" }, { "k": 3, "t": "Errors" }]
                delegate: PillButton {
                    required property var modelData
                    text: modelData.t
                    on: HealthService.priority === modelData.k
                    onClicked: HealthService.priority = modelData.k
                }
            }
            Item { width: 10; height: 1 }
            Repeater {
                model: [{ "k": "current", "t": "This boot" }, { "k": "previous", "t": "Previous boot" }, { "k": "all", "t": "Every boot" }]
                delegate: PillButton {
                    required property var modelData
                    text: modelData.t
                    on: HealthService.boot === modelData.k
                    onClicked: HealthService.boot = modelData.k
                }
            }
            Item { width: 10; height: 1 }
            PillButton {
                visible: HealthService.unit !== ""
                glyph: "󰅖"
                text: HealthService.unit
                on: true
                onClicked: HealthService.unit = ""
            }
        }

        Banner {
            width: parent.width
            level: HealthService.lastError !== "" || HealthService.logsError !== "" ? 2 : 0
            glyph: level === 2 ? "󰀨" : "󰄬"
            text: HealthMenu.view === "logs" ? HealthService.logsError : (HealthService.lastError || HealthService.lastDone)
        }
        Banner {
            width: parent.width
            visible: HealthMenu.view === "services" && HealthService.scope === "system" && !HealthService.interactive
            level: 1
            text: Translation.tr("Changing a system service needs a password, and the application does not let the system ask for it")
        }
    }

    // ── Services ──────────────────────────────────────────────────────────────
    QC.ScrollView {
        id: serviceScroll
        visible: HealthMenu.view === "services"
        anchors { top: tools.bottom; topMargin: 10; left: parent.left; right: parent.right; bottom: parent.bottom }
        clip: true
        QC.ScrollBar.horizontal.policy: QC.ScrollBar.AlwaysOff

        Column {
            id: serviceList
            width: serviceScroll.availableWidth
            spacing: 1
            Repeater {
                model: HealthMenu.view === "services" ? root._services : []
                delegate: ServiceRow {
                    required property var modelData
                    width: serviceList.width - 10
                    service: modelData
                    scope: HealthService.scope
                    expanded: root._open === modelData.name
                    onToggled: root._open = expanded ? "" : modelData.name
                }
            }
            Text {
                visible: root._services.length === 0
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                topPadding: 40
                text: HealthService.services.length === 0 ? Translation.tr("Reading the services…") : Translation.tr("No service matches")
                color: Theme.widget.textColorDim
                font.family: Theme.widget.fontFamily
                font.pixelSize: Theme.widget.fontSize
            }
        }
    }

    // ── The journal ───────────────────────────────────────────────────────────
    // Kept in place as entries arrive: what is new goes on top, the rest stays where it is.
    ListModel { id: entries }
    property var _byCursor: ({})

    function _sync(): void {
        const list = HealthService.entries
        const map = {}
        for (const e of list)
            map[e.__CURSOR] = e
        root._byCursor = map
        const top = entries.count > 0 ? entries.get(0).c : ""
        const at = top === "" ? -1 : list.findIndex(e => e.__CURSOR === top)
        if (at > 0 && entries.count + at === list.length) {
            for (let i = at - 1; i >= 0; i--)
                entries.insert(0, { "c": list[i].__CURSOR })
            return
        }
        if (at === 0 && list.length > entries.count) {
            for (let i = entries.count; i < list.length; i++)
                entries.append({ "c": list[i].__CURSOR })
            return
        }
        entries.clear()
        for (const e of list)
            entries.append({ "c": e.__CURSOR })
    }
    Connections {
        target: HealthService
        function onEntriesChanged(): void { root._sync() }
    }

    QC.ScrollView {
        visible: HealthMenu.view === "logs"
        anchors { top: tools.bottom; topMargin: 10; left: parent.left; right: parent.right; bottom: parent.bottom }
        clip: true
        QC.ScrollBar.horizontal.policy: QC.ScrollBar.AlwaysOff

        ListView {
            id: logList
            model: entries
            spacing: 0
            boundsBehavior: Flickable.StopAtBounds
            delegate: LogRow {
                required property string c
                width: logList.width - 10
                entry: root._byCursor[c] ?? ({})
                expanded: root._open === c
                onToggled: root._open = expanded ? "" : c
            }
            footer: Item {
                width: logList.width
                height: 44
                PillButton {
                    anchors.centerIn: parent
                    visible: HealthService.more && !HealthService.reading
                    glyph: "󰁅"
                    text: "Older"
                    onClicked: HealthService.older()
                }
                Text {
                    anchors.centerIn: parent
                    visible: HealthService.reading || entries.count === 0
                    text: HealthService.reading ? Translation.tr("Reading the journal…") : Translation.tr("No entry matches")
                    color: Theme.widget.textColorDim
                    font.family: Theme.widget.fontFamily
                    font.pixelSize: Theme.widget.fontSize
                }
            }
        }
    }
}
