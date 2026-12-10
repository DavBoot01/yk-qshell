pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts

import qs.services

// PageStack — a panel's pages, one shown at a time: the one PanelManager.activeContentId names while the
// panel (`panelId`) is open, kept while it closes. Every page is made at once, so each keeps its state
// from one opening to the next. The panel gives its pages in `pages` ({ id, component }); the first is
// shown for an id none has.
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
                required property var modelData
                sourceComponent: modelData.component
            }
        }
    }
}
