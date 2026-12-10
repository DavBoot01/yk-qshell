pragma ComponentBehavior: Bound

import QtQuick

import qs.themes
import qs.services
import qs.widgets

// NotificationList — the notifications the Plugin holds, on the clock page (ClockPage), by application, newest
// first: of an application with more than one, the newest, the rest behind a click; each answered — with an
// action, or a reply in text —, dismissed, an application's cleared, or all. Do-not-disturb from the header,
// for an hour, three, until tomorrow or until turned off. Shown here, they are seen.
Column {
    id: list

    spacing: 10

    // In sight, its page shown and the panel open: the popups give way to it while it is.
    property bool shown: false
    Binding {
        target: NotificationView
        property: "listShown"
        value: true
        when: list.shown
        restoreMode: Binding.RestoreBindingOrValue
    }

    // The groups opened, by key, and whether do-not-disturb's durations show.
    property var _open: ({})
    property bool _dndMenu: false

    readonly property var _loc: Qt.locale(Translation.effectiveCode)

    // Do-not-disturb's end, as a person reads it: a time today, otherwise a day and a time.
    function _until(at: real): string {
        const d = new Date(at);
        return d.toDateString() === new Date(DateTime.now).toDateString()
            ? Qt.formatTime(d, "HH:mm") : d.toLocaleDateString(list._loc, "ddd") + " " + Qt.formatTime(d, "HH:mm");
    }
    Item {
        width:  parent.width
        height: 28

        Row {
            anchors.left:           parent.left
            anchors.verticalCenter: parent.verticalCenter
            spacing: 8
            Text {
                text: Translation.tr("Notifications")
                color: Theme.widget.textColor
                font.family: Theme.widget.fontFamily
                font.pixelSize: Theme.widget.fontSize
                font.bold: true
            }
            Text {
                visible: Notifications.list.length > 0
                text: Notifications.list.length
                color: Theme.widget.textColorDim
                font.family: Theme.widget.fontFamily
                font.pixelSize: Theme.widget.fontSizeSmall
            }
        }

        Row {
            anchors.right:          parent.right
            anchors.verticalCenter: parent.verticalCenter
            spacing: 2
            // Do-not-disturb: a click turns it off, or opens how long it holds.
            FlatButton {
                text: Notifications.dnd
                    ? "󰂛" + (Notifications.dndUntil > 0 ? " " + list._until(Notifications.dndUntil) : "")
                    : "󰂚"
                square: !Notifications.dnd || Notifications.dndUntil === 0
                pixelSize: 14
                onClicked: Notifications.dnd ? Notifications.setDnd(false) : (list._dndMenu = !list._dndMenu)
            }
            FlatButton {
                visible: Notifications.list.length > 0
                text: Translation.tr("Clear all")
                onClicked: Notifications.dismissAll("")
            }
        }
    }

    // How long do-not-disturb holds.
    Flow {
        width: parent.width
        spacing: 4
        visible: list._dndMenu && !Notifications.dnd
        Repeater {
            model: [
                { "label": Translation.tr("For 1 hour"), "act": () => Notifications.setDndFor(60) },
                { "label": Translation.tr("For 3 hours"), "act": () => Notifications.setDndFor(180) },
                { "label": Translation.tr("Until tomorrow"), "act": () => Notifications.setDndTomorrow() },
                { "label": Translation.tr("Until turned off"), "act": () => Notifications.setDnd(true) }
            ]
            FlatButton {
                required property var modelData
                text: "󰂛 " + modelData.label
                onClicked: {
                    modelData.act();
                    list._dndMenu = false;
                }
            }
        }
    }

    Text {
        width: parent.width
        visible: Notifications.ready && !Notifications.held || Notifications.error !== ""
        text: Notifications.error !== "" ? Notifications.error : Notifications.serverLine
        color: Theme.widget.textColorDim
        wrapMode: Text.Wrap
        font.family: Theme.widget.fontFamily
        font.pixelSize: Theme.widget.fontSizeSmall
    }

    Text {
        width: parent.width
        visible: Notifications.list.length === 0
        text: Notifications.dnd ? Translation.tr("Do not disturb") : Translation.tr("No notifications")
        color: Theme.widget.textColorDim
        horizontalAlignment: Text.AlignHCenter
        topPadding: 6
        bottomPadding: 6
        font.family: Theme.widget.fontFamily
        font.pixelSize: Theme.widget.fontSizeSmall
    }

    // By application: the newest of each shown, the rest behind a click; an application's own
    // notifications cleared at once.
    Flickable {
        id: notes
        width: parent.width
        height: Math.min(contentHeight, 420)
        visible: Notifications.list.length > 0
        contentHeight: cards.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        Column {
            id: cards
            width: notes.width
            spacing: 10
            Repeater {
                model: Notifications.groups
                Column {
                    id: group
                    required property var modelData
                    readonly property bool open: list._open[modelData.key] === true
                    readonly property bool many: modelData.items.length > 1
                    width: cards.width
                    spacing: 6

                    Item {
                        visible: group.many
                        width: parent.width
                        height: 20
                        Text {
                            anchors { left: parent.left; leftMargin: 4; verticalCenter: parent.verticalCenter }
                            text: (group.open ? "󰅀 " : "󰅂 ") + (group.modelData.app || Translation.tr("Notification"))
                                  + "  ·  " + group.modelData.items.length
                            color: Theme.widget.textColorDim
                            font.family: Theme.widget.fontFamily
                            font.pixelSize: Theme.widget.fontSizeSmall
                            font.bold: true
                            TapHandler {
                                cursorShape: Qt.PointingHandCursor
                                onTapped: {
                                    const o = Object.assign({}, list._open);
                                    o[group.modelData.key] = !group.open;
                                    list._open = o;
                                }
                            }
                        }
                        FlatButton {
                            anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                            text: Translation.tr("Clear")
                            onClicked: Notifications.dismissGroup(group.modelData.key)
                        }
                    }

                    Repeater {
                        model: group.open ? group.modelData.items : group.modelData.items.slice(0, 1)
                        NotificationCard {
                            required property var modelData
                            width: cards.width
                            notification: modelData
                        }
                    }

                    Text {
                        visible: group.many && !group.open
                        leftPadding: 4
                        text: "+ " + (group.modelData.items.length - 1) + " " + Translation.tr("more")
                        color: Theme.colors.primary
                        font.family: Theme.widget.fontFamily
                        font.pixelSize: Theme.widget.fontSizeSmall
                        TapHandler {
                            cursorShape: Qt.PointingHandCursor
                            onTapped: {
                                const o = Object.assign({}, list._open);
                                o[group.modelData.key] = true;
                                list._open = o;
                            }
                        }
                    }
                }
            }
        }
    }
}
