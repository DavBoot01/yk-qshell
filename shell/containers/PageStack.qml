pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts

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
Item {
    id: root

    required property string panelId
    required property var pages

    implicitWidth:  parent ? parent.width  : 0
    implicitHeight: parent ? parent.height : 0

    readonly property real preferredHeight: {
        // count: read so the height follows the pages once the Repeater has made them
        const page = pageRepeater.count > 0 ? pageRepeater.itemAt(stack.currentIndex)?.item ?? null : null
        return page && page.preferredHeight !== undefined ? page.preferredHeight : 0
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
                }
            }
        }
    }
}
