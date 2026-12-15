pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import Quickshell

import qs.themes
import qs.services
import qs.modules.desktops

// LockView — the lock on one monitor: the wallpaper chosen in the settings (LockSettings), else the
// monitor's, blurred and darkened; the time and the date, who is locked out, and the password; below, the
// battery, the keyboard's layout and what plays.
// Enter checks the password (LockService.submit), Esc empties it. The time it was locked, how many tries
// failed, and what PAM says are shown under the field.
//
// What it draws, not its surface: shell.qml puts it in a SessionLock, which gives it its monitor (`screen`).
// `preview`: drawn to be looked at (LockPreview, from the settings), the password field closed to typing.
Item {
    id: surface

    property var screen: null
    property bool preview: false

    Rectangle {
        anchors.fill: parent
        color: "black"
    }

    readonly property var slot: VirtualDesktops.slots.find(s => s.connector === surface.screen?.name) ?? null
    // The image chosen in the settings (LockSettings), else the wallpaper of the desktop the monitor shows.
    readonly property string wallpaper: LockSettings.wallpaper !== "" ? Wallpapers._url(LockSettings.wallpaper)
        : slot && slot.wallpaper ? Wallpapers._url(slot.wallpaper) : ""

    Image {
        id: picture
        anchors.fill: parent
        // Decoded at the monitor's size, not the file's (a 4K picture takes 32 MB): read only once the size is
        // known, since a sourceSize of 0 is the file's own.
        source: surface.width > 0 && surface.height > 0 ? surface.wallpaper : ""
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        sourceSize: Qt.size(surface.width, surface.height)
        visible: false
    }
    MultiEffect {
        anchors.fill: parent
        source: picture
        visible: surface.wallpaper !== ""
        blurEnabled: true
        blur: 1.0
        blurMax: 64
        brightness: -0.25
        saturation: -0.2
    }
    Rectangle {
        anchors.fill: parent
        color: Qt.rgba(0, 0, 0, surface.wallpaper !== "" ? 0.35 : 0)
        gradient: surface.wallpaper !== "" ? null : backdrop
        Gradient {
            id: backdrop
            GradientStop { position: 0; color: Theme.colors.background }
            GradientStop { position: 1; color: Qt.darker(Theme.colors.background, 1.6) }
        }
    }

    // A wrong password shakes the field.
    Connections {
        target: LockService
        function onFailuresChanged(): void { if (LockService.failures > 0) shake.restart() }
    }

    Column {
        anchors.centerIn: parent
        anchors.verticalCenterOffset: -40
        spacing: 14

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Qt.formatTime(new Date(0, 0, 0, DateTime.hours, DateTime.minutes), "HH:mm")
            color: "white"
            font.family: Theme.widget.fontFamily
            font.pixelSize: 96
            font.bold: true
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: {
                const s = new Date().toLocaleDateString(Qt.locale(), "dddd d MMMM")
                return s.charAt(0).toUpperCase() + s.slice(1) + (DateTime.minutes < 0 ? "" : "")
            }
            color: Qt.rgba(1, 1, 1, 0.8)
            font.family: Theme.widget.fontFamily
            font.pixelSize: 20
        }

        Item { width: 1; height: 30 }

        // Who is locked out.
        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            width: 72
            height: 72
            radius: 36
            color: Qt.rgba(Theme.colors.primary.r, Theme.colors.primary.g, Theme.colors.primary.b, 0.25)
            border.width: 2
            border.color: Theme.colors.primary
            Text {
                anchors.centerIn: parent
                text: (SessionService.session?.user ?? Quickshell.env("USER") ?? "?").charAt(0).toUpperCase()
                color: "white"
                font.family: Theme.widget.fontFamily
                font.pixelSize: 32
                font.bold: true
            }
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: SessionService.session?.user ?? Quickshell.env("USER") ?? ""
            color: "white"
            font.family: Theme.widget.fontFamily
            font.pixelSize: 16
        }

        // The password.
        Rectangle {
            id: field
            anchors.horizontalCenter: parent.horizontalCenter
            width: 300
            height: 44
            radius: 22
            color: Qt.rgba(0, 0, 0, 0.35)
            border.width: input.activeFocus ? 2 : 1
            border.color: LockService.failed ? Theme.widget.colorCritical
                        : input.activeFocus ? Theme.colors.primary : Qt.rgba(1, 1, 1, 0.25)

            transform: Translate { id: nudge }
            SequentialAnimation {
                id: shake
                NumberAnimation { target: nudge; property: "x"; to: -12; duration: 50 }
                NumberAnimation { target: nudge; property: "x"; to: 12; duration: 70 }
                NumberAnimation { target: nudge; property: "x"; to: -6; duration: 60 }
                NumberAnimation { target: nudge; property: "x"; to: 0; duration: 50 }
            }

            TextInput {
                id: input
                anchors { left: parent.left; right: glyph.left; leftMargin: 18; rightMargin: 8; verticalCenter: parent.verticalCenter }
                focus: !surface.preview
                echoMode: TextInput.Password
                passwordCharacter: "●"
                enabled: !LockService.checking && !surface.preview
                color: "white"
                font.family: Theme.widget.fontFamily
                font.pixelSize: 16
                clip: true
                onTextChanged: if (LockService.password !== text) LockService.password = text
                Keys.onReturnPressed: LockService.submit()
                Keys.onEnterPressed: LockService.submit()
                Keys.onEscapePressed: LockService.password = ""
                Connections {
                    target: LockService
                    function onPasswordChanged(): void { if (input.text !== LockService.password) input.text = LockService.password }
                }
                Component.onCompleted: forceActiveFocus()
            }
            Text {
                anchors { left: parent.left; leftMargin: 18; verticalCenter: parent.verticalCenter }
                visible: input.text === "" && !LockService.checking
                text: Translation.tr("Password")
                color: Qt.rgba(1, 1, 1, 0.45)
                font.family: Theme.widget.fontFamily
                font.pixelSize: 15
            }
            Text {
                id: glyph
                anchors { right: parent.right; rightMargin: 16; verticalCenter: parent.verticalCenter }
                text: LockService.checking ? "󰔟" : "󰌾"
                color: Qt.rgba(1, 1, 1, 0.7)
                font.family: Theme.widget.fontFamily
                font.pixelSize: 18
                MouseArea {
                    anchors.fill: parent
                    anchors.margins: -8
                    cursorShape: Qt.PointingHandCursor
                    onClicked: LockService.submit()
                }
            }
            MouseArea {
                anchors.fill: parent
                z: -1
                onClicked: input.forceActiveFocus()
            }
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            height: 18
            text: LockService.checking ? Translation.tr("Checking…")
                : LockService.message !== "" ? LockService.message
                  + (LockService.failures > 1 ? "  ·  " + LockService.failures + " " + Translation.tr("tries") : "")
                : Translation.tr("Locked at") + " " + Qt.formatTime(new Date(surface.preview ? DateTime.now : LockService.since), "HH:mm")
            color: LockService.failed ? Theme.widget.colorCritical : Qt.rgba(1, 1, 1, 0.6)
            font.family: Theme.widget.fontFamily
            font.pixelSize: 13
        }
    }

    // ── Below: the battery, the layout, what plays ────────────────────────────
    Row {
        anchors { bottom: parent.bottom; bottomMargin: 36; horizontalCenter: parent.horizontalCenter }
        spacing: 28

        Text {
            visible: Battery.present
            text: (Battery.charging ? "󰂄 " : "󰁹 ") + Battery.percent + "%"
            color: Battery.percent <= 15 && !Battery.charging ? Theme.widget.colorCritical : Qt.rgba(1, 1, 1, 0.75)
            font.family: Theme.widget.fontFamily
            font.pixelSize: 14
        }
        Text {
            visible: KeyboardService.layouts.length > 1
            text: "󰌌 " + KeyboardService.short
            color: Qt.rgba(1, 1, 1, 0.75)
            font.family: Theme.widget.fontFamily
            font.pixelSize: 14
            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: KeyboardService.next()
            }
        }
        Text {
            visible: MediaService.playing
            width: Math.min(implicitWidth, 360)
            elide: Text.ElideRight
            text: "󰝚 " + MediaService.title + (MediaService.artist ? " · " + MediaService.artist : "")
            color: Qt.rgba(1, 1, 1, 0.75)
            font.family: Theme.widget.fontFamily
            font.pixelSize: 14
        }
    }

    Row {
        anchors { bottom: parent.bottom; right: parent.right; margins: 28 }
        spacing: 14
        Repeater {
            model: [
                { "glyph": MediaService.playing ? "󰏤" : "󰐊", "show": MediaService.available, "act": () => MediaService.playPause("") },
                { "glyph": "󰒲", "show": SessionService.may("suspend"), "act": () => SessionService.suspend() }
            ]
            delegate: Rectangle {
                id: button
                required property var modelData
                visible: modelData.show
                width: 40
                height: 40
                radius: 20
                color: hover.containsMouse ? Qt.rgba(1, 1, 1, 0.18) : Qt.rgba(1, 1, 1, 0.08)
                Text {
                    anchors.centerIn: parent
                    text: button.modelData.glyph
                    color: "white"
                    font.family: Theme.widget.fontFamily
                    font.pixelSize: 18
                }
                MouseArea {
                    id: hover
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: button.modelData.act()
                }
            }
        }
    }
}
