pragma ComponentBehavior: Bound

import QtQuick
import Quickshell

import qs.themes
import qs.services
import qs.widgets

// NotificationCard — one notification, as the popups and the right panel show it: the application's icon
// and name, when it came, its summary and body, its actions, and a close button.
//
// A click on the card answers it with its own action where it offers one; a button answers it with that
// action; × dismisses it, and so does a swipe to the left. One that takes a reply — a chat's message — has a Reply button that opens a
// field: Enter sends the text, Esc closes it. All go to the Plugin, which tells the application.
Item {
    id: card

    required property var notification
    // Where the card stands over the screen: a little more body, and a shadow of its own.
    property bool popup: false
    // The body's lines before it is cut.
    property int bodyLines: popup ? 3 : 2

    // Something was done with it: a popup leaves.
    signal acted()

    // The reply's field is open: a popup holds still, and its window takes the keyboard.
    property bool replying: false

    readonly property var n: notification
    readonly property bool critical: n.urgency === "critical"
    readonly property bool hovered: hover.hovered

    implicitHeight: content.implicitHeight + 24

    // ── Swipe to the left: dismissed ──────────────────────────────────────────
    // The card follows the pointer leftwards (a little resistance rightwards); let go past a third of its
    // width, or flung, it slides out and is dismissed as × does; short of it, it comes back. Not while a
    // reply is written, whose field takes the drags.
    property real _dx: 0
    transform: Translate { x: card._dx }
    // Let go now, it would be dismissed.
    readonly property bool _past: card._dx < -card.width / 3

    // "Remove" where the card was, as the bar's power button has it: tinted with the critical colour,
    // stronger once letting go would dismiss. It stays put while the card slides (it is moved back by the
    // card's own shift), and shows as the card leaves its place.
    Rectangle {
        id: removeBadge
        z: 10
        visible: card._dx < -4
        readonly property color ink: Theme.widget.colorCritical
        x: card.width - width - 10 - card._dx
        anchors.verticalCenter: parent.verticalCenter
        width: removeLabel.implicitWidth + 22
        height: 30
        radius: Theme.glass.radiusGroup
        color: Qt.rgba(ink.r, ink.g, ink.b, card._past ? 0.22 : 0.10)
        border.width: 1
        border.color: Qt.rgba(ink.r, ink.g, ink.b, card._past ? 0.45 : 0.25)
        opacity: Math.min(1, -card._dx / (width + 10))
        Behavior on color { ColorAnimation { duration: 120 } }
        Text {
            id: removeLabel
            anchors.centerIn: parent
            text: "󰆴  " + Translation.tr("Remove")
            color: removeBadge.ink
            font.family: Theme.widget.fontFamily
            font.pixelSize: Theme.widget.fontSizeSmall
            font.bold: card._past
        }
    }

    DragHandler {
        id: swipe
        target: null
        enabled: !card.replying
        xAxis.enabled: true
        yAxis.enabled: false
        onTranslationChanged: {
            if (active)
                card._dx = translation.x < 0 ? translation.x : translation.x * 0.2
        }
        onActiveChanged: {
            if (active)
                return
            if (card._past || (card._dx < -24 && centroid.velocity.x < -600))
                swipeOut.start()
            else
                swipeBack.start()
        }
    }
    NumberAnimation {
        id: swipeBack
        target: card; property: "_dx"; to: 0
        duration: Theme.animation.duration; easing.type: Easing.OutCubic
    }
    NumberAnimation {
        id: swipeOut
        target: card; property: "_dx"; to: -card.width
        duration: Theme.animation.duration; easing.type: Easing.InCubic
        onFinished: {
            Notifications.dismiss(card.n.id);
            card.acted();
        }
    }

    // The application's own picture, then its icon, then its desktop entry's, then a bell.
    readonly property string _iconSource: {
        const image = n.image || n.icon || "";
        if (image.startsWith("/"))
            return "file://" + image;
        if (image.startsWith("file://"))
            return image;
        for (const name of [n.icon, n.desktop_entry, n.app ? n.app.toLowerCase() : ""]) {
            if (!name || name.startsWith("/"))
                continue;
            const path = Quickshell.iconPath(name, true);
            if (path)
                return path;
        }
        return "";
    }

    function _ago(at: real): string {
        const s = Math.max(0, (DateTime.now - at) / 1000);
        if (s < 60)
            return Translation.tr("now");
        if (s < 3600)
            return Math.floor(s / 60) + " min";
        const d = new Date(at);
        const today = new Date(DateTime.now);
        return d.toDateString() === today.toDateString() ? Qt.formatTime(d, "HH:mm") : Qt.formatDate(d, "d MMM");
    }

    // A popup is glass where the theme is (Theme.glass), its rim the glass's own.
    readonly property bool _glass: card.popup && Theme.glass.enabled
    GlassPanel {
        anchors.fill: parent
        visible: card._glass
        radius: 16
    }
    Rectangle {
        anchors.fill: parent
        radius: 16
        color: card._glass ? "transparent"
             : card.popup ? Theme.bar.background
             : card.hovered ? Theme.widget.hoverBackground : Theme.widget.subtleBackground
        border.width: card.critical ? 1.5 : (card.popup && !card._glass ? 1 : 0)
        border.color: card.critical ? Theme.widget.colorCritical : Theme.surface.rimColor
        Behavior on color { ColorAnimation { duration: 120 } }
    }

    HoverHandler { id: hover }

    TapHandler {
        enabled: card.n.default_action
        cursorShape: Qt.PointingHandCursor
        onTapped: {
            Notifications.invoke(card.n.id, "default");
            card.acted();
        }
    }

    Row {
        id: content
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 12 }
        spacing: 10

        // ── Icon ──────────────────────────────────────────────────────────────
        Item {
            width: 32; height: 32
            Image {
                id: icon
                anchors.fill: parent
                source: card._iconSource
                sourceSize: Qt.size(64, 64)
                fillMode: Image.PreserveAspectFit
                asynchronous: true
                visible: status === Image.Ready
            }
            Text {
                anchors.centerIn: parent
                visible: !icon.visible
                text: card.critical ? "󰀦" : "󰂚"
                color: card.critical ? Theme.widget.colorCritical : Theme.colors.primary
                font.family: Theme.widget.fontFamily
                font.pixelSize: 22
            }
        }

        Column {
            width: parent.width - 32 - parent.spacing
            spacing: 3

            // ── App · when · × ────────────────────────────────────────────────
            Item {
                width: parent.width
                height: 18
                Text {
                    anchors { left: parent.left; right: when.left; rightMargin: 6; verticalCenter: parent.verticalCenter }
                    text: card.n.app || Translation.tr("Notification")
                    color: Theme.widget.textColorDim
                    elide: Text.ElideRight
                    font.family: Theme.widget.fontFamily
                    font.pixelSize: Theme.widget.fontSizeSmall
                }
                Text {
                    id: when
                    anchors { right: close.left; rightMargin: 6; verticalCenter: parent.verticalCenter }
                    text: card._ago(card.n.at)
                    color: Theme.widget.textColorDim
                    font.family: Theme.widget.fontFamily
                    font.pixelSize: Theme.widget.fontSizeSmall - 1
                }
                Rectangle {
                    id: close
                    anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                    width: 20; height: 20; radius: 10
                    color: closeHover.hovered ? Theme.widget.hoverBackground : "transparent"
                    Text {
                        anchors.centerIn: parent
                        text: "󰅖"
                        color: Theme.widget.textColorDim
                        font.family: Theme.widget.fontFamily
                        font.pixelSize: 12
                    }
                    HoverHandler { id: closeHover; cursorShape: Qt.PointingHandCursor }
                    TapHandler {
                        onTapped: {
                            Notifications.dismiss(card.n.id);
                            card.acted();
                        }
                    }
                }
            }

            // ── Summary and body ──────────────────────────────────────────────
            Text {
                width: parent.width
                text: card.n.summary
                visible: text !== ""
                color: Theme.widget.textColor
                font.family: Theme.widget.fontFamily
                font.pixelSize: Theme.widget.fontSize
                font.bold: true
                elide: Text.ElideRight
                textFormat: Text.PlainText
            }
            Text {
                width: parent.width
                text: card.n.body
                visible: text !== ""
                color: Theme.widget.textColorDim
                font.family: Theme.widget.fontFamily
                font.pixelSize: Theme.widget.fontSizeSmall
                wrapMode: Text.Wrap
                maximumLineCount: card.bodyLines
                elide: Text.ElideRight
                textFormat: Text.PlainText
            }

            // ── Actions ───────────────────────────────────────────────────────
            Flow {
                width: parent.width
                spacing: 6
                topPadding: 4
                visible: card.n.actions.length > 0 || (card.n.reply ?? null) !== null

                // The reply, first: it opens the field below.
                Rectangle {
                    id: replyButton
                    visible: (card.n.reply ?? null) !== null && !card.replying
                    width: replyLabel.implicitWidth + 20
                    height: 24
                    radius: 12
                    color: replyHover.hovered ? Qt.rgba(Theme.colors.primary.r, Theme.colors.primary.g, Theme.colors.primary.b, 0.28)
                                              : Qt.rgba(Theme.colors.primary.r, Theme.colors.primary.g, Theme.colors.primary.b, 0.14)
                    Text {
                        id: replyLabel
                        anchors.centerIn: parent
                        text: "󰑚 " + (card.n.reply?.label || Translation.tr("Reply"))
                        color: Theme.colors.primary
                        font.family: Theme.widget.fontFamily
                        font.pixelSize: Theme.widget.fontSizeSmall
                    }
                    HoverHandler { id: replyHover; cursorShape: Qt.PointingHandCursor }
                    TapHandler {
                        onTapped: {
                            card.replying = true;
                            replyInput.forceActiveFocus();
                        }
                    }
                }

                Repeater {
                    model: card.n.actions
                    Rectangle {
                        id: action
                        required property var modelData
                        width: label.implicitWidth + 20
                        height: 24
                        radius: 12
                        color: actionHover.hovered ? Qt.rgba(Theme.colors.primary.r, Theme.colors.primary.g, Theme.colors.primary.b, 0.28)
                                                   : Qt.rgba(Theme.colors.primary.r, Theme.colors.primary.g, Theme.colors.primary.b, 0.14)
                        Text {
                            id: label
                            anchors.centerIn: parent
                            text: action.modelData.label
                            color: Theme.colors.primary
                            font.family: Theme.widget.fontFamily
                            font.pixelSize: Theme.widget.fontSizeSmall
                        }
                        HoverHandler { id: actionHover; cursorShape: Qt.PointingHandCursor }
                        TapHandler {
                            onTapped: {
                                Notifications.invoke(card.n.id, action.modelData.key);
                                card.acted();
                            }
                        }
                    }
                }
            }

            // ── The reply ────────────────────────────────────────────────────
            Rectangle {
                visible: card.replying
                width: parent.width
                height: 32
                radius: 10
                color: Theme.widget.subtleBackground
                border.width: 1
                border.color: replyInput.activeFocus ? Theme.colors.primary : Theme.surface.rimColor

                TextInput {
                    id: replyInput
                    anchors { left: parent.left; right: send.left; leftMargin: 10; rightMargin: 6; verticalCenter: parent.verticalCenter }
                    color: Theme.widget.textColor
                    font.family: Theme.widget.fontFamily
                    font.pixelSize: Theme.widget.fontSizeSmall
                    clip: true
                    selectByMouse: true
                    Keys.onReturnPressed: card._send()
                    Keys.onEnterPressed: card._send()
                    Keys.onEscapePressed: {
                        text = "";
                        card.replying = false;
                    }
                    Text {
                        anchors.fill: parent
                        visible: parent.text === ""
                        text: card.n.reply?.placeholder || Translation.tr("Write a reply")
                        color: Theme.widget.textColorDim
                        font: parent.font
                        verticalAlignment: Text.AlignVCenter
                    }
                }
                Text {
                    id: send
                    anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
                    text: "󰒊"
                    color: replyInput.text.trim() !== "" ? Theme.colors.primary : Theme.widget.textColorDim
                    font.family: Theme.widget.fontFamily
                    font.pixelSize: 14
                    TapHandler { cursorShape: Qt.PointingHandCursor; onTapped: card._send() }
                }
            }
        }
    }

    function _send(): void {
        const text = replyInput.text.trim();
        if (text === "")
            return;
        Notifications.reply(card.n.id, text);
        replyInput.text = "";
        card.replying = false;
        card.acted();
    }
}
