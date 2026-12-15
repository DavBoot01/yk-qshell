pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell

import qs.themes
import qs.services

// LockPreview — the lock screen as it would look, over the focused monitor, without locking: from the
// settings (LockSettingsPanel), to see the wallpaper chosen. A click or any key closes it; the password
// field takes nothing.
//
//   LockPreview.open() / close()
//
// shell.qml puts `view` in a ScreenOverlay, on `screen`.
Singleton {
    id: root

    readonly property bool opened: root._open
    readonly property bool wanted: root._wanted || root._open
    readonly property var screen: root._screen

    function open(): void {
        root._screen = Screens.focused()
        root._wanted = true
        Qt.callLater(() => { if (root._wanted) root._open = true })
    }
    function close(): void {
        root._wanted = false
        root._open = false
    }

    property bool _open: false
    property bool _wanted: false
    property var _screen: null

    property Component view: Component {
        Item {
            id: win

            readonly property bool shown: root._open || look.opacity > 0
            readonly property bool wantsKeyboard: root._open

            LockView {
                id: look
                anchors.fill: parent
                screen: root._screen
                preview: true
                opacity: root._open ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: Theme.animation.duration } }
            }

            Text {
                anchors { top: parent.top; topMargin: 28; horizontalCenter: parent.horizontalCenter }
                opacity: look.opacity * 0.7
                text: Translation.tr("Preview — click or press a key to close")
                color: "white"
                font.family: Theme.widget.fontFamily
                font.pixelSize: Theme.widget.fontSize
            }

            MouseArea {
                anchors.fill: parent
                onClicked: root.close()
            }
            Item {
                anchors.fill: parent
                focus: root._open
                Keys.onPressed: event => {
                    event.accepted = true
                    root.close()
                }
            }
        }
    }
}
