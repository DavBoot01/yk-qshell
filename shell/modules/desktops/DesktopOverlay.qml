pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland

import qs.themes
import qs.services

// DesktopOverlay — a card in the middle of every monitor, to tell slots and desktops apart.
//
//   DesktopOverlay.identify()   // for a few seconds: the monitor's slot, its declaration and
//                               // connector, the desktop it shows and the monitor profile
//
// Without being asked it shows a smaller card when the desktop changes (VirtualDesktops.switched):
// the desktop's number and name, on every monitor that shows it. A static slot, which keeps its own
// workspace, shows none; nor does a monitor hyprland-vdm does not manage.
//
// The windows take no input and reserve no room: the cards are over everything, and clicks go
// through them. A screen is matched to its slot by its name, which is the connector.
//
// A singleton, so that DesktopOptions and shell.qml's IPC reach it; its windows are made at the first
// reference (shell.qml touches it at startup, so that the first change of desktop shows a card).
Singleton {
    id: root

    // ── Settings ──────────────────────────────────────────────────────────────
    property bool osdEnabled: true
    property int  identifyDuration: 3000
    property int  osdDuration: 900

    // ── API ───────────────────────────────────────────────────────────────────
    function initialize(): void {}

    function identify(): void {
        root._show("identify", root.identifyDuration)
    }

    // ── State ─────────────────────────────────────────────────────────────────
    // "" (nothing shown), "identify" or "osd"
    property string _mode: ""

    function _show(mode: string, duration: int): void {
        if (!VirtualDesktops.available)
            return
        root._mode = mode
        hideTimer.interval = duration
        hideTimer.restart()
    }

    Timer {
        id: hideTimer
        onTriggered: root._mode = ""
    }

    Connections {
        target: VirtualDesktops
        function onSwitched(desktop: int): void {
            // An identify showing stays: it says more, and the desktop in it follows.
            if (root.osdEnabled && root._mode !== "identify")
                root._show("osd", root.osdDuration)
        }
    }

    function _desktopName(index: int): string {
        const d = VirtualDesktops.desktops.find(d => d.index === index)
        return d && d.name !== "" ? d.name : Translation.tr("Desktop") + " " + index
    }

    // ── One window per screen ─────────────────────────────────────────────────
    Variants {
        model: Quickshell.screens

        PanelWindow {
            id: win

            required property var modelData
            screen: modelData

            // The slot this screen is, or null when hyprland-vdm does not manage it.
            readonly property var slot: VirtualDesktops.slots.find(s => s.connector === win.modelData.name) ?? null
            readonly property bool identifying: root._mode === "identify"
            readonly property bool shows: root._mode === "identify"
                || (root._mode === "osd" && win.slot !== null && win.slot.desktop > 0)

            WlrLayershell.namespace: "myshell:desktops"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
            exclusiveZone: 0
            exclusionMode: ExclusionMode.Ignore
            color: "transparent"
            mask: Region {}

            // No anchors: the compositor centres the window on its screen.
            implicitWidth:  card.implicitWidth
            implicitHeight: card.implicitHeight
            visible: win.shows || card.opacity > 0

            Rectangle {
                id: card

                // The content of the mode shown last, kept while the card fades out.
                property bool big: true
                Connections {
                    target: win
                    function onShowsChanged(): void {
                        if (win.shows)
                            card.big = win.identifying
                    }
                    function onIdentifyingChanged(): void {
                        if (win.shows)
                            card.big = win.identifying
                    }
                }

                anchors.fill: parent
                implicitWidth:  (card.big ? identifyBody.implicitWidth : osdBody.implicitWidth) + 2 * card.pad
                implicitHeight: (card.big ? identifyBody.implicitHeight : osdBody.implicitHeight) + 2 * card.pad
                readonly property real pad: card.big ? 28 : 18

                radius: Theme.bubble.radius
                color: Theme.bubble.background
                border.width: 1
                border.color: Theme.colors.outline

                opacity: win.shows ? 1 : 0
                scale:   win.shows ? 1 : 0.92
                Behavior on opacity { NumberAnimation { duration: Theme.animation.duration } }
                Behavior on scale   { NumberAnimation { duration: Theme.animation.duration; easing.type: Easing.OutQuad } }

                // ── Identify: slot, declaration, connector, desktop, profile ─────
                Column {
                    id: identifyBody
                    anchors.centerIn: parent
                    visible: card.big
                    spacing: 6

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: !win.slot ? Translation.tr("Not managed")
                            : Translation.tr("Slot") + " " + win.slot.slot
                        color: win.slot ? Theme.colors.primary : Theme.widget.textColorDim
                        font.family:    Theme.widget.fontFamily
                        font.pixelSize: 44
                        font.bold:      true
                    }
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: win.slot && win.slot.output !== ""
                            ? win.slot.output + "  ·  " + win.modelData.name
                            : win.modelData.name
                        color: Theme.widget.textColor
                        font.family:    Theme.widget.fontFamily
                        font.pixelSize: Theme.widget.fontSizeLarge
                    }
                    Item { width: 1; height: 6 }
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        visible: win.slot !== null
                        text: !win.slot ? ""
                            : win.slot.static ? Translation.tr("Static: its own workspace")
                            : win.slot.desktop + "  ·  " + root._desktopName(win.slot.desktop)
                        color: Theme.widget.textColor
                        font.family:    Theme.widget.fontFamily
                        font.pixelSize: 22
                        font.bold:      true
                    }
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        visible: text !== ""
                        text: {
                            const p = VirtualDesktops.profile
                            if (!p || !p.name)
                                return ""
                            return Translation.tr("Monitor profile") + ": " + p.name
                                + (p.forced ? " (" + Translation.tr("forced") + ")" : "")
                        }
                        color: Theme.widget.textColorDim
                        font.family:    Theme.widget.fontFamily
                        font.pixelSize: Theme.widget.fontSizeSmall
                    }
                }

                // ── OSD: the desktop shown now ─────────────────────────────────
                Row {
                    id: osdBody
                    anchors.centerIn: parent
                    visible: !card.big
                    spacing: 14

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: win.slot ? win.slot.desktop : ""
                        color: Theme.colors.primary
                        font.family:    Theme.widget.fontFamily
                        font.pixelSize: 40
                        font.bold:      true
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: win.slot && win.slot.desktop > 0 ? root._desktopName(win.slot.desktop) : ""
                        color: Theme.widget.textColor
                        font.family:    Theme.widget.fontFamily
                        font.pixelSize: 22
                    }
                }
            }
        }
    }
}
