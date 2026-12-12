pragma ComponentBehavior: Bound

import QtQuick
import Quickshell

import qs.themes
import qs.services
import qs.widgets

// TransferPopups — files over Bluetooth, told over the screen as it happens, bottom right on the focused
// monitor: a file a device offers, with its answer, and a transfer that came to its end — a file received,
// with the way to open it or its folder; one sent; one that failed.
//
// An offer stays until it is answered, here or in a panel, or until the Plugin gives it up after 60 s; an
// end leaves after `timeout`, and stays while the pointer is on it. None pops up while the Bluetooth page
// or the manager shows the same, nor under do-not-disturb.
//
// The stack, not its window: shell.qml puts it in a PopupStack, bottom right.
Item {
    id: stack

    property int timeout: 8000

    // For its window (PopupStack): its size, and whether it shows.
    implicitWidth: 380
    implicitHeight: list.contentHeight + 12
    readonly property bool shown: popups.count > 0

    // The Bluetooth page or the manager is open: what it shows is not told again.
    readonly property bool _shown: BluetoothService._wanted

    // {key, kind: "offer" | "ended", item}: an offer by its request, an end by its transfer.
    ListModel { id: popups }
    property var _items: ({})

    function _add(key: string, kind: string, item: var): void {
        const items = Object.assign({}, stack._items);
        items[key] = item;
        stack._items = items;
        for (let i = 0; i < popups.count; i++)
            if (popups.get(i).key === key)
                return;
        popups.insert(0, { "key": key, "kind": kind });
    }
    function _remove(key: string): void {
        for (let i = 0; i < popups.count; i++) {
            if (popups.get(i).key === key) {
                popups.remove(i);
                return;
            }
        }
    }

    Connections {
        target: BluetoothService
        function onOffered(offer: var): void {
            if (!stack._shown)
                stack._add("offer:" + offer.request_id, "offer", offer);
        }
        function onEnded(transfer: var): void {
            if (stack._shown || Notifications.dnd)
                return;
            // One the person gave up needs no telling.
            if (transfer.status === "cancelled")
                return;
            stack._add("ended:" + transfer.transfer_id, "ended", transfer);
        }
        // An offer answered or given up elsewhere leaves the screen.
        function onOffersChanged(): void {
            const open = {};
            for (const o of BluetoothService.offers)
                open["offer:" + o.request_id] = true;
            for (let i = popups.count - 1; i >= 0; i--) {
                const p = popups.get(i);
                if (p.kind === "offer" && !open[p.key])
                    popups.remove(i);
            }
        }
    }
    on_ShownChanged: if (_shown) {
        for (let i = popups.count - 1; i >= 0; i--)
            if (popups.get(i).kind === "offer")
                popups.remove(i);
    }

    // A small button, as the manager draws them.
    component Action: Rectangle {
        id: action
        property string text: ""
        property bool primary: false
        signal clicked()
        implicitWidth: label.implicitWidth + 20
        implicitHeight: 26
        radius: Theme.rounding.button
        color: action.primary ? Qt.rgba(Theme.colors.primary.r, Theme.colors.primary.g, Theme.colors.primary.b, hover.containsMouse ? 0.32 : 0.2)
             : hover.containsMouse ? Theme.widget.hoverBackground : Theme.widget.subtleBackground
        Text {
            id: label
            anchors.centerIn: parent
            text: Translation.tr(action.text)
            color: action.primary ? Theme.colors.primary : Theme.widget.textColor
            font.family: Theme.widget.fontFamily
            font.pixelSize: Theme.widget.fontSizeSmall
        }
        MouseArea {
            id: hover
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: action.clicked()
        }
    }

    ListView {
        id: list
        anchors { fill: parent; bottomMargin: 2; leftMargin: 6; rightMargin: 6 }
        interactive: false
        spacing: 8
        verticalLayoutDirection: ListView.BottomToTop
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

        delegate: Item {
            id: card
            required property string key
            required property string kind

            readonly property var item: stack._items[key] ?? ({})
            readonly property bool _offer: kind === "offer"
            readonly property bool _in: _offer || item.direction === "in"
            readonly property bool _failed: !_offer && item.status === "error"
            readonly property string _who: item.alias || item.address || ""

            width: list.width
            implicitHeight: body.implicitHeight + 24

            // Glass where the theme is (Theme.glass), its rim the glass's own.
            GlassPanel {
                anchors.fill: parent
                visible: Theme.glass.enabled
                radius: 16
            }
            Rectangle {
                anchors.fill: parent
                radius: 16
                color: Theme.glass.enabled ? "transparent" : Theme.bar.background
                border.width: card._offer ? 1.5 : card._failed || !Theme.glass.enabled ? 1 : 0
                border.color: card._offer ? Theme.widget.colorWarn
                            : card._failed ? Theme.widget.colorCritical : Theme.surface.rimColor
            }

            HoverHandler { id: cardHover }

            Timer {
                interval: stack.timeout
                running: !card._offer && !cardHover.hovered
                onTriggered: stack._remove(card.key)
            }

            Row {
                id: body
                anchors { left: parent.left; right: parent.right; top: parent.top; margins: 12 }
                spacing: 10

                Text {
                    width: 32
                    text: card._failed ? "󰀦" : card._in ? "󰁅" : "󰁝"
                    color: card._offer ? Theme.widget.colorWarn
                         : card._failed ? Theme.widget.colorCritical : Theme.widget.colorOk
                    font.family: Theme.widget.fontFamily
                    font.pixelSize: 22
                    horizontalAlignment: Text.AlignHCenter
                }

                Column {
                    width: parent.width - 32 - parent.spacing
                    spacing: 4

                    Text {
                        width: parent.width
                        text: (card._offer ? Translation.tr("Bluetooth · a file offered by")
                             : card._failed ? (card._in ? Translation.tr("Bluetooth · not received from")
                                                        : Translation.tr("Bluetooth · not sent to"))
                             : card._in ? Translation.tr("Bluetooth · received from")
                             : Translation.tr("Bluetooth · sent to")) + " " + card._who
                        color: Theme.widget.textColorDim
                        elide: Text.ElideRight
                        font.family: Theme.widget.fontFamily
                        font.pixelSize: Theme.widget.fontSizeSmall
                    }
                    Text {
                        width: parent.width
                        text: card.item.name || ""
                        color: Theme.widget.textColor
                        elide: Text.ElideMiddle
                        font.family: Theme.widget.fontFamily
                        font.pixelSize: Theme.widget.fontSize
                        font.bold: true
                    }
                    Text {
                        width: parent.width
                        visible: text !== ""
                        text: card._offer ? (card.item.size > 0 ? BluetoothGlyphs.size(card.item.size) : "")
                            : (!card._failed && card._in && card.item.path) ? card.item.path : ""
                        color: Theme.widget.textColorDim
                        elide: Text.ElideMiddle
                        font.family: Theme.widget.fontFamily
                        font.pixelSize: Theme.widget.fontSizeSmall
                    }

                    Row {
                        spacing: 6
                        topPadding: 4
                        visible: card._offer || (card._in && !card._failed && !!card.item.path)

                        Action {
                            visible: card._offer
                            text: "Accept"
                            primary: true
                            onClicked: BluetoothService.answerOffer(card.item.request_id, true)
                        }
                        Action {
                            visible: card._offer
                            text: "Refuse"
                            onClicked: BluetoothService.answerOffer(card.item.request_id, false)
                        }
                        Action {
                            visible: !card._offer
                            text: "Open"
                            primary: true
                            onClicked: {
                                Quickshell.execDetached(["xdg-open", card.item.path]);
                                stack._remove(card.key);
                            }
                        }
                        Action {
                            visible: !card._offer
                            text: "Show in folder"
                            onClicked: {
                                BluetoothService.showFile(card.item.path);
                                stack._remove(card.key);
                            }
                        }
                        Action {
                            visible: !card._offer
                            text: "Close"
                            onClicked: stack._remove(card.key)
                        }
                    }
                }
            }
        }
    }
}
