pragma ComponentBehavior: Bound

import QtQuick
import Quickshell

import qs.services

// BubbleMenu — the base of what a module shows in the speech bubble (BubblePanel): a singleton that hands
// the bubble its content and opens it, pointing at a chip, a square, any item.
//
//   pragma Singleton
//   BubbleMenu {
//       contentId: "storage"
//       bodyWidth: 400
//       content: Component { Column { width: parent.width; … } }   // its height sizes the bubble
//   }
//   StorageBubble.show(chip)
//
// The content is made each time the bubble opens and let go once it has closed: what it holds lives in
// the singleton; what it must do as it opens (take the keyboard…) it does in its Component.onCompleted.
Singleton {
    id: root

    // Its id in the bubble (PanelManager's content id).
    property string contentId
    property Component content
    // The body's width; its height is the content's.
    property real bodyWidth: 280

    readonly property bool shown: PanelManager.isOpen("bubble", root.contentId)
    // What it points at, last opened.
    property Item anchorItem: null

    function show(anchor: Item): void {
        if (!anchor)
            return
        root.anchorItem = anchor
        PanelManager.openBubble(root.contentId, root.content, anchor, root.bodyWidth)
    }
    function hide(): void {
        if (root.shown)
            PanelManager.close()
    }
}
