pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts

import qs.themes
import qs.services

// PageStack — a panel's pages, one shown at a time: the one PanelManager.activeContentId names while the
// panel (`panelId`) is open, kept while it closes. Every page is made at once, so each keeps its state
// from one opening to the next. The panel gives its pages in `pages` ({ id, component }); the first is
// shown for an id none has.
//
// A page knows nothing of the panel: one with a `shown` property is told whether it is the one shown,
// the panel open; its `done()` signal closes the panel.
//
// `preferredHeight` is the shown page's: the panel fits it.
//
// A page may ask for another of the panel's with an `opened(page)` signal (the control centre, for its
// Wi-Fi…): it is shown, and a line above it leads back (PanelManager.backPage), named by the page left's
// `title` in `pages`. A page's `settingsAsked()` opens the settings in their place.
Item {
    id: root

    required property string panelId
    required property var pages

    implicitWidth:  parent ? parent.width  : 0
    implicitHeight: parent ? parent.height : 0

    readonly property real preferredHeight: {
        // count: read so the height follows the pages once the Repeater has made them
        const page = pageRepeater.count > 0 ? pageRepeater.itemAt(stack.currentIndex)?.item ?? null : null
        return page && page.preferredHeight !== undefined ? page.preferredHeight + root._backHeight : 0
    }

    // ── Back to the page left ─────────────────────────────────────────────────
    readonly property string _back: PanelManager.activePanelId === root.panelId ? PanelManager.backPage : ""
    readonly property real _backHeight: root._back !== "" ? backLine.height + 8 : 0

    Rectangle {
        id: backLine
        visible: root._back !== ""
        width: backRow.implicitWidth + 20
        height: 30
        radius: Theme.glass.enabled ? Theme.glass.radiusChip : Theme.rounding.button
        color: backMouse.containsMouse ? Theme.widget.hoverBackground : "transparent"
        Row {
            id: backRow
            anchors.centerIn: parent
            spacing: 6
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: "󰅁"
                color: Theme.widget.textColor
                font.family: Theme.widget.fontFamily
                font.pixelSize: Theme.widget.fontSize
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: Translation.tr(root.pages.find(p => p.id === root._back)?.title ?? "Back")
                color: Theme.widget.textColor
                font.family: Theme.widget.fontFamily
                font.pixelSize: Theme.widget.fontSizeSmall + 1
                font.bold: true
            }
        }
        MouseArea {
            id: backMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: PanelManager.back()
        }
    }

    // The page shown, kept while the panel closes and the manager has let go.
    property string _page: PanelManager.activeContentId
    Connections {
        target: PanelManager
        function onActiveContentIdChanged(): void {
            if (PanelManager.activePanelId === root.panelId)
                root._page = PanelManager.activeContentId
        }
    }

    StackLayout {
        id: stack
        anchors.fill: parent
        anchors.topMargin: root._backHeight

        currentIndex: Math.max(0, root.pages.findIndex(p => p.id === root._page))

        Repeater {
            id: pageRepeater
            model: root.pages
            delegate: Loader {
                id: pageLoader
                required property int index
                required property var modelData
                sourceComponent: modelData.component

                readonly property bool shown: PanelManager.activePanelId === root.panelId
                    && root.pages.findIndex(p => p.id === PanelManager.activeContentId) === pageLoader.index
                Binding {
                    target:   pageLoader.item
                    property: "shown"
                    value:    pageLoader.shown
                    when:     pageLoader.item !== null && "shown" in pageLoader.item
                }

                // A page that is done (a choice made, an action that leaves) closes the panel.
                Connections {
                    target: pageLoader.item
                    ignoreUnknownSignals: true
                    function onDone(): void { PanelManager.close() }
                    function onOpened(page: string): void { PanelManager.drill(page) }
                    function onSettingsAsked(): void { PanelManager.openSettings("", PanelManager.activeScreen) }
                }
            }
        }
    }
}
