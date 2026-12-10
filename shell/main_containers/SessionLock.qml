pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland

import qs.services

// SessionLock — the session's lock (ext-session-lock): while LockService.locked, a surface over every
// monitor, and nothing else of the session shown nor reachable. The compositor saying every output is
// covered is told to LockService, which tells the Plugin session.
//
//   SessionLock { content: Component { LockView {} } }
//
// `content` is made on each monitor's surface and given it (`screen`). Should the shell end while locked,
// the compositor keeps the session locked, and the shell started again locks at once
// (SessionService.lockWanted).
Scope {
    id: root

    property Component content

    WlSessionLock {
        id: lock
        locked: LockService.locked
        onSecureChanged: LockService.secure = lock.secure

        WlSessionLockSurface {
            id: surface
            color: "black"

            property var item: null
            Component.onCompleted: {
                surface.item = root.content.createObject(holder)
                surface.item.anchors.fill = holder
                surface.item.screen = Qt.binding(() => surface.screen)
            }
            Component.onDestruction: if (surface.item) surface.item.destroy()

            Item {
                id: holder
                anchors.fill: parent
            }
        }
    }
}
