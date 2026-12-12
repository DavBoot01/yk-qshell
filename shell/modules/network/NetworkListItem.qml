pragma ComponentBehavior: Bound

import QtQuick

import qs.themes
import qs.services
import qs.widgets

// NetworkListItem — single row in the WiFi network list.
//
// Props: ssid, signal (0-100), security ("WPA2"|"none"|...), active (bool)
// Emits: connectRequested(ssid) when connect button is clicked.
//
// As glass has it (Theme.glass), a card: the network joined tinted and rimmed in cyan, the others sunk into
// the glass; under the name, whether it is joined and how it is secured; Connect filled in cyan.
Item {
    id: root

    property string ssid:     ""
    property int    signal:   0
    property string security: "none"
    property bool   active:   false

    signal connectRequested(string ssid)

    readonly property bool _glass: Theme.glass.enabled
    readonly property color _cyan: Theme.glass.cyan
    readonly property bool _secured: root.security !== "none" && root.security !== ""

    implicitHeight: root._glass ? 52 : 44
    implicitWidth:  parent ? parent.width : 0

    // ── Background ────────────────────────────────────────────────────────────
    Well {
        anchors.fill: parent
        visible: root._glass && !root.active
        radius: 14
    }
    Rectangle {
        anchors.fill: parent
        visible: root._glass
        radius: 14
        color: root.active ? Qt.rgba(root._cyan.r, root._cyan.g, root._cyan.b, 0.10)
             : rowHover.containsMouse ? Theme.widget.hoverBackground : "transparent"
        border.width: root.active ? 1 : 0
        border.color: Qt.rgba(root._cyan.r, root._cyan.g, root._cyan.b, 0.32)
    }
    Rectangle {
        anchors.fill: parent
        visible: !root._glass
        radius: Theme.rounding.button
        color: root.active
            ? Qt.rgba(
                Theme.colors.primary.r,
                Theme.colors.primary.g,
                Theme.colors.primary.b, 0.12)
            : rowHover.containsMouse
                ? Theme.widget.hoverBackground
                : "transparent"

        Behavior on color { ColorAnimation { duration: Theme.animation.duration } }
    }

    // ── Signal icon ───────────────────────────────────────────────────────────
    Text {
        id: signalIcon
        anchors { left: parent.left; leftMargin: root._glass ? 14 : 6; verticalCenter: parent.verticalCenter }
        text:
            root.signal >= 75 ? "󰤨" :
            root.signal >= 50 ? "󰤥" :
            root.signal >= 25 ? "󰤢" :
                                "󰤟"
        color: root.active
            ? (root._glass ? root._cyan : Theme.colors.primary)
            : root.signal >= 50
                ? (root._glass ? Theme.glass.textSoft : Theme.widget.textColorDim)
                : Theme.widget.colorWarn
        font.family:    Theme.widget.fontFamily
        font.pixelSize: root._glass ? 18 : Theme.widget.fontSize

        Behavior on color { ColorAnimation { duration: Theme.animation.duration } }
    }

    // ── SSID label ────────────────────────────────────────────────────────────
    Text {
        id: ssidLabel
        anchors {
            left: signalIcon.right; leftMargin: root._glass ? 12 : 8
            right: securityIcon.left; rightMargin: 8
            verticalCenter: parent.verticalCenter
            verticalCenterOffset: root._glass ? -8 : 0
        }
        text:           root.ssid
        color:          root.active && !root._glass ? Theme.colors.primary : Theme.widget.textColor
        font.family:    root._glass ? Theme.glass.sans : Theme.widget.fontFamily
        font.pixelSize: Theme.widget.fontSize
        font.bold:      root.active
        font.weight:    root.active ? Font.Bold : root._glass ? Font.DemiBold : Font.Normal
        elide:          Text.ElideRight

        Behavior on color { ColorAnimation { duration: Theme.animation.duration } }
    }

    // Glass: whether it is joined, and how it is secured.
    Text {
        visible: root._glass
        anchors { left: ssidLabel.left; right: ssidLabel.right; top: ssidLabel.bottom; topMargin: 2 }
        text: (root.active ? Translation.tr("Connected") + " · " : "")
            + (root._secured ? root.security : Translation.tr("Unsecured"))
        color: root.active ? root._cyan : Theme.widget.textColorDim
        font.family: Theme.widget.fontFamily
        font.pixelSize: Theme.widget.fontSizeSmall
        elide: Text.ElideRight
    }

    // ── Security icon ─────────────────────────────────────────────────────────
    Text {
        id: securityIcon
        anchors { right: connectBtn.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
        text:    root._secured && !root._glass ? "󰒃" : ""
        color:   Theme.widget.textColorDim
        font.family:    Theme.widget.fontFamily
        font.pixelSize: Theme.widget.fontSizeSmall
    }

    // ── Connect button / active indicator ────────────────────────────────────
    Item {
        id: connectBtn
        anchors { right: parent.right; rightMargin: root._glass ? 10 : 6; verticalCenter: parent.verticalCenter }
        width:  visible ? connectLabel.implicitWidth + (root._glass ? 28 : 16) : 0
        height: root._glass ? 32 : 24
        visible: !root.active

        Rectangle {
            anchors.fill: parent
            radius: root._glass ? 10 : Theme.rounding.button
            color: root._glass ? (btnHover.containsMouse ? Qt.lighter(root._cyan, 1.12) : root._cyan)
                 : btnHover.containsMouse
                ? Theme.widget.activeBackground
                : Theme.widget.hoverBackground

            Behavior on color { ColorAnimation { duration: Theme.animation.duration } }
        }

        Text {
            id: connectLabel
            anchors.centerIn: parent
            text:           WiFiService.connectingTo === root.ssid ? "…" : "Connect"
            color:          root._glass ? Theme.glass.onAccent : Theme.widget.textColor
            font.family:    Theme.widget.fontFamily
            font.pixelSize: Theme.widget.fontSizeSmall
            font.bold:      root._glass
        }

        MouseArea {
            id: btnHover
            anchors.fill: parent
            hoverEnabled: true
            cursorShape:  Qt.PointingHandCursor
            enabled:      WiFiService.connectingTo === ""
            onClicked:    root.connectRequested(root.ssid)
        }
    }

    // Connected checkmark
    Text {
        anchors { right: parent.right; rightMargin: root._glass ? 16 : 8; verticalCenter: parent.verticalCenter }
        visible: root.active
        text:    "󰄬"
        color:   root._glass ? root._cyan : Theme.colors.primary
        font.family:    Theme.widget.fontFamily
        font.pixelSize: Theme.widget.fontSize
    }

    // ── Hover for row ─────────────────────────────────────────────────────────
    MouseArea {
        id: rowHover
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.NoButton
    }
}
