pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick

import qs.containers

// ClipboardMenu — the clipboard's history in CenterOverlay ("center-overlay", contentId "clipboard"):
// opened with `qs ipc call clipboard menu`, which a key of the compositor's calls (Super+V, say).
CenterMenu {
    id: root

    contentId: "clipboard"
    content: Component { ClipboardPanel {} }
}
