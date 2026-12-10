pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls.Basic as QC

import qs.themes
import qs.services
import qs.widgets

// UpdatesPanel — what waits to be installed, in the middle of the screen (UpdatesMenu, contentId
// "updates"), in two views:
//
//   Packages  the repositories' and the AUR's, searched, each with the version it leaves and the one it
//             takes; above them when the system was last upgraded and looked at, a reboot a new kernel
//             wants, and the buttons to look now and to upgrade in a terminal
//   News      Arch Linux's news, newest first: a click opens it. Read before upgrading: some ask for a
//             hand
//
// Everything comes from UpdatesService, from the Plugin updates. Tab and Shift+Tab turn the view; Esc
// empties the search, then closes.
FocusScope {
    id: root

    // Done here (a choice made, an action that leaves): whoever shows it closes it.
    signal done()
    focus: true

    readonly property real preferredWidth: 720
    readonly property real preferredHeight: 620

    readonly property var _views: [
        { "id": "packages", "icon": "󰏗", "label": "Packages", "count": UpdatesService.count },
        { "id": "news", "icon": "󰎕", "label": "News", "count": UpdatesService.news.filter(n => n.at > UpdatesService.lastUpgrade).length }
    ]

    readonly property var _packages: {
        const q = search.text.trim().toLowerCase()
        return UpdatesService.packages.concat(UpdatesService.aur).filter(p => q === "" || p.name.toLowerCase().includes(q))
    }

    function _ago(ms: real): string {
        if (!ms)
            return Translation.tr("never")
        const m = Math.round((Date.now() - ms) / 60000)
        if (m < 1) return Translation.tr("just now")
        if (m < 60) return m + " min " + Translation.tr("ago")
        const h = Math.round(m / 60)
        if (h < 48) return h + " h " + Translation.tr("ago")
        return Math.round(h / 24) + " " + Translation.tr("days ago")
    }

    Component.onCompleted: search.input.forceActiveFocus()

    Keys.onPressed: event => {
        if (event.key === Qt.Key_Tab) UpdatesMenu.view = tabs.turned(1)
        else if (event.key === Qt.Key_Backtab) UpdatesMenu.view = tabs.turned(-1)
        else if (event.key === Qt.Key_Escape) root.done()
        else return
        event.accepted = true
    }

    ViewTabs {
        id: tabs
        anchors { top: parent.top; horizontalCenter: parent.horizontalCenter }
        views: root._views
        current: UpdatesMenu.view
        onChosen: id => UpdatesMenu.view = id
    }

    Column {
        id: tools
        anchors { top: tabs.bottom; topMargin: 12; left: parent.left; right: parent.right }
        spacing: 8

        Text {
            width: parent.width
            elide: Text.ElideRight
            text: !UpdatesService.ready ? Translation.tr("Reading…")
                : (UpdatesService.checking ? "󰑓  " + Translation.tr("Looking…") : "󰄬  " + Translation.tr("Looked") + " " + root._ago(UpdatesService.checkedAt))
                  + "  ·  " + Translation.tr("last upgraded") + " " + root._ago(UpdatesService.lastUpgrade)
                  + "  ·  " + Translation.tr("kernel") + " " + UpdatesService.kernel
                  + (UpdatesService.helper ? "  ·  " + Translation.tr("AUR through") + " " + UpdatesService.helper : "")
            color: Theme.widget.textColorDim
            font.family: Theme.widget.fontFamily
            font.pixelSize: Theme.widget.fontSizeSmall
        }

        Banner {
            width: parent.width
            level: 1
            glyph: "󰜉"
            text: UpdatesService.reboot ? Translation.tr("A new kernel was installed: restart to use it, and to load new modules") : ""
        }
        Banner {
            width: parent.width
            level: 2
            text: UpdatesService.lastError || UpdatesService.errors.join(" · ")
        }

        Row {
            width: parent.width
            spacing: 6
            SearchBox {
                id: search
                visible: UpdatesMenu.view === "packages"
                width: parent.width - buttons.width - parent.spacing
                hint: "Search a package"
            }
            Row {
                id: buttons
                spacing: 6
                anchors.verticalCenter: parent.verticalCenter
                PillButton {
                    glyph: "󰑓"
                    text: UpdatesService.checking ? "Looking…" : "Look now"
                    enabled: !UpdatesService.checking
                    onClicked: UpdatesService.check()
                }
                PillButton {
                    glyph: "󰚰"
                    text: "Upgrade"
                    on: UpdatesService.count > 0
                    enabled: UpdatesService.count > 0
                    onClicked: { root.done(); UpdatesService.upgrade() }
                }
            }
        }
    }

    QC.ScrollView {
        id: scroll
        anchors { top: tools.bottom; topMargin: 10; left: parent.left; right: parent.right; bottom: parent.bottom }
        clip: true
        QC.ScrollBar.horizontal.policy: QC.ScrollBar.AlwaysOff

        Column {
            id: list
            width: scroll.availableWidth - 10
            spacing: 2

            Repeater {
                model: UpdatesMenu.view === "packages" ? root._packages : []
                delegate: Item {
                    id: pkg
                    required property var modelData
                    width: list.width
                    height: 28
                    Text {
                        anchors { left: parent.left; leftMargin: 6; verticalCenter: parent.verticalCenter }
                        width: parent.width * 0.42
                        elide: Text.ElideRight
                        text: pkg.modelData.name
                        color: Theme.widget.textColor
                        font.family: Theme.widget.fontFamily
                        font.pixelSize: Theme.widget.fontSize
                        font.bold: pkg.modelData.repo === "core" || pkg.modelData.name.startsWith("linux")
                    }
                    Text {
                        anchors { left: parent.left; leftMargin: parent.width * 0.44; verticalCenter: parent.verticalCenter }
                        width: parent.width * 0.44
                        elide: Text.ElideMiddle
                        text: pkg.modelData.from + "  →  " + pkg.modelData.to
                        color: Theme.widget.textColorDim
                        font.family: Theme.widget.fontFamily
                        font.pixelSize: Theme.widget.fontSizeSmall
                    }
                    Text {
                        anchors { right: parent.right; rightMargin: 6; verticalCenter: parent.verticalCenter }
                        text: pkg.modelData.repo
                        color: pkg.modelData.repo === "aur" ? Theme.widget.colorWarn : Theme.colors.primary
                        font.family: Theme.widget.fontFamily
                        font.pixelSize: Theme.widget.fontSizeSmall
                    }
                }
            }

            Repeater {
                model: UpdatesMenu.view === "news" ? UpdatesService.news : []
                delegate: Rectangle {
                    id: item
                    required property var modelData
                    readonly property bool _fresh: modelData.at > UpdatesService.lastUpgrade
                    width: list.width
                    height: newsColumn.implicitHeight + 16
                    radius: Theme.rounding.card
                    color: newsHover.containsMouse ? Theme.widget.activeBackground : Theme.widget.subtleBackground
                    Column {
                        id: newsColumn
                        anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; margins: 10 }
                        Text {
                            width: parent.width
                            wrapMode: Text.WordWrap
                            text: (item._fresh ? "󰎔  " : "") + item.modelData.title
                            color: item._fresh ? Theme.colors.primary : Theme.widget.textColor
                            font.family: Theme.widget.fontFamily
                            font.pixelSize: Theme.widget.fontSize
                            font.bold: item._fresh
                        }
                        Text {
                            text: new Date(item.modelData.at).toLocaleDateString(Qt.locale(), "d MMMM yyyy")
                                + (item._fresh ? "  ·  " + Translation.tr("since the last upgrade: read it before upgrading") : "")
                            color: Theme.widget.textColorDim
                            font.family: Theme.widget.fontFamily
                            font.pixelSize: Theme.widget.fontSizeSmall
                        }
                    }
                    MouseArea {
                        id: newsHover
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: { root.done(); UpdatesService.openLink(item.modelData.link) }
                    }
                }
            }

            Text {
                visible: UpdatesService.ready && (UpdatesMenu.view === "packages" ? root._packages.length === 0 : UpdatesService.news.length === 0)
                width: list.width
                horizontalAlignment: Text.AlignHCenter
                topPadding: 40
                text: UpdatesMenu.view === "news" ? Translation.tr("No news read yet")
                    : search.text !== "" ? Translation.tr("Nothing matches")
                    : UpdatesService.checkedAt ? "󰄬  " + Translation.tr("The system is up to date") : Translation.tr("Not looked at yet")
                color: Theme.widget.textColorDim
                font.family: Theme.widget.fontFamily
                font.pixelSize: Theme.widget.fontSize
            }
        }
    }
}
