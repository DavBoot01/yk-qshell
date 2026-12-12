pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects

import qs.themes
import qs.services

// SessionPanel — the session's end and the host's power, in the middle of the screen (SessionMenu, contentId
// "session"): six actions in a row, each a key away.
//
//   Lock  Log out  Suspend  Hibernate  Reboot  Power off
//
// What cannot be taken back — log out, reboot, power off — asks once more: the action counts down from ten
// seconds and happens at zero, or at once with a second click or Enter; Esc or another click gives it up.
// Lock, suspend and hibernate happen at once, the panel closed first so that it is not what the screen shows
// on the way back. An action logind does not allow is shown, dimmed, and does nothing.
//
// Below: whether the host is kept awake, the next reboot to the firmware's setup where the host can, and
// who holds the host back from sleeping, folded until asked for. Everything comes from SessionService, from
// the Plugin session.
// Left and Right, or 1 to 6, choose; Enter acts; Esc closes.
FocusScope {
    id: root

    // Done here (a choice made, an action that leaves): whoever shows it closes it.
    signal done()
    focus: true

    readonly property real preferredWidth: 760
    readonly property real preferredHeight: column.implicitHeight + 8

    readonly property var _actions: [
        { "id": "lock",      "glyph": "󰌾", "label": "Lock",      "can": "",          "confirm": false, "key": "L" },
        { "id": "logout",    "glyph": "󰍃", "label": "Log out",   "can": "",          "confirm": true,  "key": "E" },
        { "id": "suspend",   "glyph": "󰒲", "label": "Suspend",   "can": "suspend",   "confirm": false, "key": "S" },
        { "id": "hibernate", "glyph": "󰋊", "label": "Hibernate", "can": "hibernate", "confirm": false, "key": "H" },
        { "id": "reboot",    "glyph": "󰜉", "label": "Reboot",    "can": "reboot",    "confirm": true,  "key": "R" },
        { "id": "poweroff",  "glyph": "󰐥", "label": "Power off", "can": "poweroff",  "confirm": true,  "key": "P" }
    ]

    property int _selected: 0
    // The action counting down, "" while none is; and its seconds left.
    property string _pending: ""
    property int _left: 0
    property bool _firmware: false
    // Whether the list of who holds the host back is shown: folded until asked for.
    property bool _inhibitorsOpen: false

    function _allowed(a: var): bool {
        return SessionService.ready && (a.can === "" ? SessionService.available : SessionService.may(a.can))
    }

    function _run(id: string): void {
        root._pending = ""
        root.done()
        switch (id) {
        case "lock": LockService.lock(); break
        case "logout": SessionService.logout(); break
        case "suspend": SessionService.suspend(); break
        case "hibernate": SessionService.hibernate(); break
        case "reboot": SessionService.reboot(root._firmware); break
        case "poweroff": SessionService.poweroff(); break
        }
    }

    function _activate(index: int): void {
        const a = root._actions[index]
        if (!a || !root._allowed(a))
            return
        root._selected = index
        if (!a.confirm || root._pending === a.id) {
            root._run(a.id)
            return
        }
        root._pending = a.id
        root._left = 10
    }

    Timer {
        interval: 1000
        repeat: true
        running: root._pending !== ""
        onTriggered: {
            root._left -= 1
            if (root._left <= 0)
                root._run(root._pending)
        }
    }

    Keys.onPressed: event => {
        if (event.key === Qt.Key_Escape && root._pending !== "") {
            root._pending = ""
            event.accepted = true
        } else if (event.key === Qt.Key_Left) {
            root._selected = (root._selected + root._actions.length - 1) % root._actions.length
            event.accepted = true
        } else if (event.key === Qt.Key_Right || event.key === Qt.Key_Tab) {
            root._selected = (root._selected + 1) % root._actions.length
            event.accepted = true
        } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) {
            root._activate(root._selected)
            event.accepted = true
        } else if (event.key >= Qt.Key_1 && event.key <= Qt.Key_6) {
            root._activate(event.key - Qt.Key_1)
            event.accepted = true
        } else {
            const i = root._actions.findIndex(a => event.text.toUpperCase() === a.key)
            if (i >= 0) {
                root._activate(i)
                event.accepted = true
            }
        }
    }

    Column {
        id: column
        width: parent.width
        spacing: 16

        // ── Who and since when ────────────────────────────────────────────────
        Text {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            readonly property var _s: SessionService.session
            text: !SessionService.ready ? Translation.tr("Reading the session…")
                : !_s ? Translation.tr("No graphical session")
                : _s.user + " · " + (_s.desktop || _s.type) + " · " + Translation.tr("since") + " "
                  + Qt.formatDateTime(new Date(_s.since), "ddd d MMM, hh:mm")
            color: Theme.widget.textColorDim
            font.family:    Theme.widget.fontFamily
            font.pixelSize: Theme.widget.fontSizeSmall
        }

        // ── The actions ───────────────────────────────────────────────────────
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 12

            Repeater {
                model: root._actions
                delegate: Rectangle {
                    id: tile
                    required property var modelData
                    required property int index
                    readonly property bool _allowed: root._allowed(modelData)
                    readonly property bool _selected: root._selected === index
                    readonly property bool _pending: root._pending === modelData.id
                    readonly property bool _danger: modelData.confirm

                    // Glass (Theme.glass): the tile chosen lit in the accent — the critical colour for power
                    // off, or while it waits for a second click —, raised, with a glow; its glyph in a box.
                    readonly property bool _glass: Theme.glass.enabled
                    readonly property color _ink: _pending || modelData.id === "poweroff"
                        ? Theme.widget.colorCritical : Theme.colors.primary
                    readonly property bool _lit: _selected || _pending

                    width: _glass ? 116 : 108
                    height: _glass ? 132 : 112
                    radius: _glass ? 18 : Theme.rounding.card ?? 14
                    opacity: _allowed ? 1 : 0.35
                    color: _glass
                        ? (_lit ? Qt.rgba(_ink.r, _ink.g, _ink.b, 0.15)
                           : hover.containsMouse ? Theme.widget.hoverBackground : Theme.widget.subtleBackground)
                        : _pending ? Qt.rgba(Theme.widget.colorCritical.r, Theme.widget.colorCritical.g, Theme.widget.colorCritical.b, 0.22)
                        : _selected || hover.containsMouse ? Theme.widget.activeBackground
                        : Theme.widget.subtleBackground
                    border.width: _glass ? (_lit ? 1.5 : 1) : _selected ? 2 : 0
                    border.color: _glass ? (_lit ? _ink : Qt.rgba(140 / 255, 170 / 255, 1, 0.12))
                        : _pending ? Theme.widget.colorCritical : Theme.colors.primary
                    transform: Translate { y: tile._glass && tile._lit ? -2 : 0 }

                    Behavior on color { ColorAnimation { duration: Theme.animation.duration } }

                    RectangularShadow {
                        anchors.fill: parent
                        z: -1
                        visible: tile._glass && tile._lit
                        radius: tile.radius
                        blur: 26
                        color: Qt.rgba(tile._ink.r, tile._ink.g, tile._ink.b, 0.27)
                    }

                    Column {
                        anchors.centerIn: parent
                        spacing: tile._glass ? 10 : 8
                        Rectangle {
                            anchors.horizontalCenter: parent.horizontalCenter
                            width: tile._glass ? 48 : glyph.implicitWidth
                            height: tile._glass ? 48 : glyph.implicitHeight
                            radius: 14
                            color: !tile._glass ? "transparent"
                                 : tile._lit ? tile._ink : Qt.rgba(140 / 255, 170 / 255, 1, 0.08)
                            Text {
                                id: glyph
                                anchors.centerIn: parent
                                text: tile._pending ? String(root._left) : tile.modelData.glyph
                                color: tile._glass
                                    ? (tile._lit ? Theme.glass.onAccent
                                       : tile.modelData.id === "poweroff" ? Theme.widget.colorCritical
                                       : Theme.glass.textSoft)
                                    : tile._pending ? Theme.widget.colorCritical
                                    : tile._selected ? Theme.colors.primary : Theme.widget.textColor
                                font.family:    Theme.widget.fontFamily
                                font.pixelSize: tile._glass ? 24 : 34
                            }
                        }
                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: tile._pending ? Translation.tr("Click again") : Translation.tr(tile.modelData.label)
                            color: tile._pending ? Theme.widget.colorCritical
                                 : tile._glass ? (tile._lit ? "white" : Theme.glass.textSoft)
                                 : Theme.widget.textColor
                            font.family:    Theme.widget.fontFamily
                            font.pixelSize: tile._glass ? Theme.widget.fontSize : Theme.widget.fontSizeSmall
                            font.bold: tile._selected || tile._glass
                        }
                        Rectangle {
                            anchors.horizontalCenter: parent.horizontalCenter
                            width: key.implicitWidth + (tile._glass ? 14 : 0)
                            height: key.implicitHeight + (tile._glass ? 2 : 0)
                            radius: 6
                            color: "transparent"
                            border.width: tile._glass ? 1 : 0
                            border.color: Qt.rgba(140 / 255, 170 / 255, 1, 0.22)
                            Text {
                                id: key
                                anchors.centerIn: parent
                                text: tile.modelData.key
                                color: Theme.widget.textColorDim
                                font.family:    tile._glass ? Theme.glass.mono : Theme.widget.fontFamily
                                font.pixelSize: Theme.widget.fontSizeSmall - 1
                            }
                        }
                    }

                    MouseArea {
                        id: hover
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: tile._allowed ? Qt.PointingHandCursor : Qt.ArrowCursor
                        onEntered: root._selected = tile.index
                        onClicked: {
                            if (root._pending !== "" && root._pending !== tile.modelData.id)
                                root._pending = ""
                            else
                                root._activate(tile.index)
                        }
                    }
                }
            }
        }

        // ── What counts down, and how to give it up ───────────────────────────
        Text {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            visible: root._pending !== ""
            readonly property var _a: root._actions.find(a => a.id === root._pending)
            text: _a ? Translation.tr(_a.label) + (root._pending === "reboot" && root._firmware ? " " + Translation.tr("to the firmware's setup") : "")
                       + " " + Translation.tr("in") + " " + root._left + " s · " + Translation.tr("Enter now, Esc to give it up") : ""
            color: Theme.widget.colorCritical
            font.family:    Theme.widget.fontFamily
            font.pixelSize: Theme.widget.fontSize
        }

        // ── Keep awake, firmware ──────────────────────────────────────────────
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 10

            Rectangle {
                id: awake
                height: 30
                width: awakeRow.implicitWidth + 24
                radius: height / 2
                color: SessionService.keepAwake
                    ? Qt.rgba(Theme.colors.primary.r, Theme.colors.primary.g, Theme.colors.primary.b, awakeHover.containsMouse ? 0.3 : 0.2)
                    : awakeHover.containsMouse ? Theme.widget.activeBackground : Theme.widget.hoverBackground
                opacity: SessionService.available ? 1 : 0.4
                Row {
                    id: awakeRow
                    anchors.centerIn: parent
                    spacing: 6
                    Text {
                        text: SessionService.keepAwake ? "󰅶" : "󰛊"
                        color: SessionService.keepAwake ? Theme.colors.primary : Theme.widget.textColor
                        font.family: Theme.widget.fontFamily
                        font.pixelSize: Theme.widget.fontSize
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: Translation.tr(SessionService.keepAwake ? "Kept awake" : "Keep awake")
                        color: SessionService.keepAwake ? Theme.colors.primary : Theme.widget.textColor
                        font.family: Theme.widget.fontFamily
                        font.pixelSize: Theme.widget.fontSizeSmall
                    }
                }
                MouseArea {
                    id: awakeHover
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: SessionService.setKeepAwake(!SessionService.keepAwake)
                }
            }

            Rectangle {
                visible: SessionService.may("firmware-setup")
                height: 30
                width: fwRow.implicitWidth + 24
                radius: height / 2
                color: root._firmware
                    ? Qt.rgba(Theme.widget.colorWarn.r, Theme.widget.colorWarn.g, Theme.widget.colorWarn.b, 0.22)
                    : fwHover.containsMouse ? Theme.widget.activeBackground : Theme.widget.hoverBackground
                Row {
                    id: fwRow
                    anchors.centerIn: parent
                    spacing: 6
                    Text {
                        text: "󰍛"
                        color: root._firmware ? Theme.widget.colorWarn : Theme.widget.textColor
                        font.family: Theme.widget.fontFamily
                        font.pixelSize: Theme.widget.fontSize
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: Translation.tr("Reboot to the firmware")
                        color: root._firmware ? Theme.widget.colorWarn : Theme.widget.textColor
                        font.family: Theme.widget.fontFamily
                        font.pixelSize: Theme.widget.fontSizeSmall
                    }
                }
                MouseArea {
                    id: fwHover
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root._firmware = !root._firmware
                }
            }
        }

        // ── What holds the host back ──────────────────────────────────────────
        Column {
            width: parent.width
            spacing: 3
            visible: SessionService.inhibitors.length > 0

            Rectangle {
                width:  inhibitorsHeader.implicitWidth + 16
                height: inhibitorsHeader.implicitHeight + 8
                x: -8
                radius: Theme.rounding.button
                color: inhibitorsHover.containsMouse ? Theme.widget.hoverBackground : "transparent"

                Row {
                    id: inhibitorsHeader
                    anchors { left: parent.left; leftMargin: 8; verticalCenter: parent.verticalCenter }
                    spacing: 6
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: root._inhibitorsOpen ? "󰅀" : "󰅂"
                        color: Theme.widget.textColorDim
                        font.family:    Theme.widget.fontFamily
                        font.pixelSize: Theme.widget.fontSizeSmall
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        readonly property int _blocking: SessionService.inhibitors.filter(i => i.mode === "block").length
                        text: Translation.tr("Holding the host back") + " · " + SessionService.inhibitors.length
                              + (_blocking > 0 ? "  (󰒲 " + _blocking + ")" : "")
                        color: _blocking > 0 ? Theme.widget.textColor : Theme.widget.textColorDim
                        font.family:    Theme.widget.fontFamily
                        font.pixelSize: Theme.widget.fontSizeSmall
                        font.bold: true
                    }
                }
                MouseArea {
                    id: inhibitorsHover
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root._inhibitorsOpen = !root._inhibitorsOpen
                }
            }
            Repeater {
                model: root._inhibitorsOpen ? SessionService.inhibitors : []
                delegate: Text {
                    required property var modelData
                    width: parent.width
                    elide: Text.ElideRight
                    text: (modelData.mode === "block" ? "󰒲  " : "󰔟  ") + modelData.who + " · " + modelData.what.replace(/:/g, ", ")
                          + " · " + modelData.why
                    color: modelData.mode === "block" ? Theme.widget.textColor : Theme.widget.textColorDim
                    font.family:    Theme.widget.fontFamily
                    font.pixelSize: Theme.widget.fontSizeSmall
                }
            }
        }

        Text {
            width: parent.width
            visible: SessionService.lastError !== "" || SessionService.error !== ""
            wrapMode: Text.WordWrap
            text: "󰀨  " + (SessionService.lastError || SessionService.error)
            color: Theme.widget.colorCritical
            font.family:    Theme.widget.fontFamily
            font.pixelSize: Theme.widget.fontSizeSmall
        }
    }
}
