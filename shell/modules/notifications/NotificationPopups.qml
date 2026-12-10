pragma ComponentBehavior: Bound

import QtQuick

import qs.services

// NotificationPopups — a notification over the screen as it comes, top right under the bar, on the focused
// monitor.
//
// A popup shows what Notifications.arrived hands it, newest on top, at most `kept` at once. It leaves when
// its time runs out — the application's `expire_ms`, or `timeout` — and stays while the pointer is on it; a
// critical one, or one whose application asked for no expiry, stays until it is answered or dismissed.
// Leaving the screen is not leaving the list: the notification stays in the right panel until dismissed.
// None pops up under do-not-disturb (the Plugin marks those `quiet`), nor while the right panel shows them.
//
// The stack, not its window: shell.qml puts it in a PopupStack, top right.
Item {
    id: stack

    // How long a popup stays where the application does not say, and how many at once.
    property int timeout: 6000
    property int kept: 4
    // The keyboard only while a reply is written in one of the popups.
    property int _replying: 0
    readonly property bool wantsKeyboard: stack._replying > 0

    // For its window (PopupStack): its size, and whether it shows.
    implicitWidth: 380
    implicitHeight: list.contentHeight + 12
    readonly property bool shown: popups.count > 0

    // The notifications shown, by id: the model holds ids, so that a replacement updates its card in place.
    property var _byId: ({})
    ListModel { id: popups }

    readonly property bool _panelShows: PanelManager.activePanelId === "side-right"
        && PanelManager.activeContentId === "clock"

    function _remove(id: int): void {
        for (let i = 0; i < popups.count; i++) {
            if (popups.get(i).nid === id) {
                popups.remove(i);
                return;
            }
        }
    }

    Connections {
        target: Notifications
        function onArrived(n: var): void {
            if (n.quiet || stack._panelShows)
                return;
            const byId = Object.assign({}, stack._byId);
            byId[n.id] = n;
            stack._byId = byId;
            for (let i = 0; i < popups.count; i++) {
                if (popups.get(i).nid === n.id) {
                    popups.setProperty(i, "stamp", n.at);
                    return;
                }
            }
            popups.insert(0, { "nid": n.id, "stamp": n.at });
            while (popups.count > stack.kept)
                popups.remove(popups.count - 1);
        }
        // Gone from the list — dismissed here, in the panel, or closed by its application: gone from the screen.
        function onListChanged(): void {
            const ids = {};
            for (const n of Notifications.list)
                ids[n.id] = true;
            for (let i = popups.count - 1; i >= 0; i--) {
                if (!ids[popups.get(i).nid])
                    popups.remove(i);
            }
        }
    }

    // Opening the panel takes them off the screen: they are all there.
    on_PanelShowsChanged: if (_panelShows) popups.clear()

    ListView {
        id: list
        anchors { fill: parent; topMargin: 2; leftMargin: 6; rightMargin: 6 }
        interactive: false
        spacing: 8
        model: popups

        add: Transition {
            ParallelAnimation {
                NumberAnimation { property: "x"; from: 60; to: 0; duration: 380; easing.type: Easing.OutQuart }
                NumberAnimation { property: "opacity"; from: 0; to: 1; duration: 260; easing.type: Easing.OutQuad }
            }
        }
        remove: Transition {
            ParallelAnimation {
                NumberAnimation { property: "x"; to: 80; duration: 260; easing.type: Easing.InQuad }
                NumberAnimation { property: "opacity"; to: 0; duration: 220 }
            }
        }
        displaced: Transition {
            NumberAnimation { property: "y"; duration: 300; easing.type: Easing.OutQuart }
        }

        delegate: NotificationCard {
            id: popup
            required property int nid
            required property real stamp

            width: list.width
            popup: true
            notification: stack._byId[nid] ?? { id: nid, summary: "", body: "", actions: [], at: stamp }
            onActed: stack._remove(nid)
            onReplyingChanged: stack._replying += replying ? 1 : -1
            Component.onDestruction: if (replying) stack._replying -= 1

            readonly property int _life: notification.urgency === "critical" || notification.expire_ms === 0 ? 0
                : notification.expire_ms > 0 ? notification.expire_ms : stack.timeout

            Timer {
                id: life
                interval: popup._life
                running: popup._life > 0 && !popup.hovered && !popup.replying
                onTriggered: stack._remove(popup.nid)
            }
            // A replacement shows again for its whole time.
            onStampChanged: if (life.running) life.restart()
        }
    }
}
