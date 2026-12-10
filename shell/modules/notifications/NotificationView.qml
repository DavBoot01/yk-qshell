pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell

// NotificationView — what the module's views tell each other: whether the list of notifications
// (NotificationList) is in sight, where the popups give way to it.
Singleton {
    property bool listShown: false
}
