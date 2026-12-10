pragma ComponentBehavior: Bound

import QtQuick

import qs.themes
import qs.services
import qs.containers
import qs.modules.storage

// StorageGadget — always there: a disk, and how many removable drives are plugged in; a click opens the
// disks manager, a right click the drives in a bubble, each unmounted with one click
BarChip {
    id: storageChip
    panelId:         "center-overlay"
    panelContentId:  "storage"
    panelContent:    StorageMenu.content
    takesRightClick: true
    onRightClicked:  StorageBubble.open(storageChip)
    Component.onCompleted:   StorageBubble.register(storageChip)
    Component.onDestruction: StorageBubble.unregister(storageChip)
    content: Component {
        GlyphLabel {
            glyph: "󰋊"
            glyphColor: StorageService.drives.some(d => d.failing) ? Theme.widget.colorCritical : Theme.widget.textColor
            text: StorageService.removable.length > 0 ? StorageService.removable.length : ""
            textColor: Theme.colors.primary
        }
    }
}
