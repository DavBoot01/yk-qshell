pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick

import qs.containers

// SessionMenu — lock, log out, suspend, hibernate, reboot, power off, in CenterOverlay ("center-overlay",
// contentId "session"): opened by the power button at the end of the bar, from the power page, or with
// `qs ipc call session menu`.
CenterMenu {
    id: root

    contentId: "session"
    content: Component { SessionPanel {} }
}
