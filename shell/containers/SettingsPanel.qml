pragma ComponentBehavior: Bound

import QtQuick

import qs.themes
import qs.services

// SettingsPanel — the settings, in CenterOverlay (contentId "settings"): the managers that set things up
// (PanelManager.sections, each a CenterMenu with a `section`), listed by group in a column, beside the
// one shown. A click on one opens it as its own opener would (its `open()`); its view is the manager's
// panel, as it was on its own, under the section's title and its line (`sectionAbout`), and its `done()`
// closes the settings.
//
// Above the sections, the host they are of (`host`) and whether the shell reaches it (`live`): told by
// whoever makes the panel (main_containers/Settings), a container reading no service of a subject.
FocusScope {
    id: root

    signal done()

    property string host: ""
    property bool live: false

    focus: true

    readonly property real _sideWidth: 210
    readonly property color _soft: Theme.glass.enabled ? Theme.glass.textSoft : Theme.widget.textColor
    readonly property Item _shown: section.item
    readonly property real preferredWidth: root._sideWidth + 1 + 16
        + Math.max(860, root._shown && root._shown.preferredWidth ? root._shown.preferredWidth : 0)
    readonly property real preferredHeight: head.height + 18
        + Math.max(620, root._shown && root._shown.preferredHeight ? root._shown.preferredHeight : 0)
    readonly property string _sans: Theme.glass.enabled ? Theme.glass.sans : Theme.widget.fontFamily

    readonly property var _menu: PanelManager.sections.find(m => m.section === PanelManager.section) ?? null
    readonly property var _groups: [
        { "id": "connections", "title": "Connections" },
        { "id": "devices",     "title": "Devices" },
        { "id": "system",      "title": "System" },
        { "id": "appearance",  "title": "Appearance" }
    ]

    function _step(by: int): void {
        const list = PanelManager.sections
        const i = list.findIndex(m => m.section === PanelManager.section)
        const next = list[(i + by + list.length) % list.length]
        if (next)
            next.open(PanelManager.activeScreen)
    }

    // Ctrl+Tab and Ctrl+Shift+Tab, Ctrl+PgDown and Ctrl+PgUp: the next section, the one before.
    Keys.priority: Keys.BeforeItem
    Keys.onPressed: event => {
        if (!(event.modifiers & Qt.ControlModifier))
            return
        if (event.key === Qt.Key_Tab || event.key === Qt.Key_PageDown) {
            root._step(1)
            event.accepted = true
        } else if (event.key === Qt.Key_Backtab || event.key === Qt.Key_PageUp) {
            root._step(-1)
            event.accepted = true
        }
    }

    // ── The sections ──────────────────────────────────────────────────────────
    Flickable {
        id: side
        anchors { left: parent.left; top: parent.top; bottom: parent.bottom }
        width: root._sideWidth
        contentHeight: list.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        Column {
            id: list
            width: parent.width
            spacing: 2

            // The mark and the name.
            Row {
                spacing: 10
                leftPadding: 6
                bottomPadding: 14
                Rectangle {
                    width: 30
                    height: 30
                    radius: 9
                    color: "transparent"
                    border.width: 2
                    border.color: Theme.colors.primary
                    Text {
                        anchors.centerIn: parent
                        text: "󰒓"
                        color: Theme.colors.primary
                        font.family: Theme.widget.fontFamily
                        font.pixelSize: 15
                    }
                }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: Translation.tr("Settings")
                    color: Theme.widget.textColor
                    font.family: root._sans
                    font.pixelSize: Theme.widget.fontSize + 7
                    font.bold: true
                }
            }

            // The host, and whether the shell reaches it.
            Rectangle {
                width: parent.width
                height: hostColumn.implicitHeight + 24
                radius: Theme.glass.enabled ? Theme.glass.radiusWell : Theme.rounding.card
                color: Theme.glass.enabled ? Theme.glass.chipFill : Theme.widget.subtleBackground
                border.width: 1
                border.color: Theme.glass.enabled ? Theme.glass.chipBorder : "transparent"
                Column {
                    id: hostColumn
                    anchors { left: parent.left; right: parent.right; margins: 14; verticalCenter: parent.verticalCenter }
                    spacing: 5
                    Text {
                        text: Translation.tr("Host").toUpperCase()
                        color: Theme.widget.textColorDim
                        font.family: root._sans
                        font.pixelSize: Theme.widget.fontSizeSmall - 1
                        font.bold: true
                        font.letterSpacing: 0.8
                    }
                    Row {
                        spacing: 8
                        Rectangle {
                            anchors.verticalCenter: parent.verticalCenter
                            width: 7
                            height: 7
                            radius: 3.5
                            color: root.live ? Theme.widget.colorOk : Theme.widget.textColorDim
                        }
                        Text {
                            width: hostColumn.width - 15
                            elide: Text.ElideRight
                            text: root.host !== "" ? root.host : Translation.tr("This host")
                            color: Theme.widget.textColor
                            font.family: Theme.glass.enabled ? Theme.glass.mono : Theme.widget.fontFamily
                            font.pixelSize: Theme.widget.fontSize
                        }
                    }
                    Text {
                        text: root.live ? Translation.tr("Live") : Translation.tr("Not reached")
                        color: Theme.widget.textColorDim
                        font.family: root._sans
                        font.pixelSize: Theme.widget.fontSizeSmall
                    }
                }
            }

            Item { width: 1; height: 6 }

            Repeater {
                model: root._groups
                delegate: Column {
                    id: group
                    required property var modelData
                    readonly property var members: PanelManager.sections.filter(m => m.sectionGroup === group.modelData.id)
                    width: list.width
                    spacing: 2
                    visible: members.length > 0

                    Text {
                        width: parent.width
                        leftPadding: 10
                        topPadding: 10
                        bottomPadding: 4
                        text: Translation.tr(group.modelData.title).toUpperCase()
                        color: Theme.widget.textColorDim
                        font.family: Theme.glass.enabled ? Theme.glass.sans : Theme.widget.fontFamily
                        font.pixelSize: Theme.widget.fontSizeSmall
                        font.bold: true
                        font.letterSpacing: 0.8
                    }

                    Repeater {
                        model: group.members
                        delegate: Item {
                            id: entry
                            required property var modelData
                            readonly property bool current: entry.modelData.section === PanelManager.section
                            width: group.width
                            height: 40

                            Rectangle {
                                anchors.fill: parent
                                radius: Theme.glass.enabled ? Theme.glass.radiusChip : Theme.rounding.button
                                color: entry.current ? (Theme.glass.enabled ? Theme.glass.selectFill : Theme.widget.activeBackground)
                                     : entryMouse.containsMouse ? Theme.widget.hoverBackground : "transparent"
                                border.width: entry.current && Theme.glass.enabled ? 1 : 0
                                border.color: Theme.glass.selectBorder
                            }
                            // The section shown: a bar of the accent at its start.
                            Rectangle {
                                visible: entry.current
                                anchors { left: parent.left; verticalCenter: parent.verticalCenter }
                                width: 3
                                height: parent.height - 14
                                radius: 1.5
                                color: Theme.colors.primary
                            }
                            Row {
                                anchors { left: parent.left; leftMargin: 12; verticalCenter: parent.verticalCenter }
                                spacing: 12
                                Text {
                                    width: 20
                                    horizontalAlignment: Text.AlignHCenter
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: entry.modelData.sectionGlyph
                                    color: entry.current ? Theme.colors.primary : root._soft
                                    font.family: Theme.widget.fontFamily
                                    font.pixelSize: Theme.widget.fontSize + 3
                                }
                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: Translation.tr(entry.modelData.sectionTitle)
                                    color: entry.current ? Theme.widget.textColor : root._soft
                                    font.family: Theme.glass.enabled ? Theme.glass.sans : Theme.widget.fontFamily
                                    font.pixelSize: Theme.widget.fontSize + 1
                                    font.bold: entry.current
                                }
                            }
                            MouseArea {
                                id: entryMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: entry.modelData.open(PanelManager.activeScreen)
                            }
                        }
                    }
                }
            }
        }
    }

    Rectangle {
        id: rule
        anchors { left: side.right; leftMargin: 8; top: parent.top; bottom: parent.bottom }
        width: 1
        color: Theme.glass.enabled ? Theme.glass.wellBorder : Theme.widget.textColorDim
        opacity: Theme.glass.enabled ? 1 : 0.25
    }

    // ── The section shown ─────────────────────────────────────────────────────
    // Its title and what it holds.
    Column {
        id: head
        anchors { left: rule.right; leftMargin: 20; right: parent.right; top: parent.top; topMargin: 4 }
        spacing: 6
        Text {
            width: parent.width
            elide: Text.ElideRight
            text: root._menu ? Translation.tr(root._menu.sectionTitle) : ""
            color: Theme.widget.textColor
            font.family: root._sans
            font.pixelSize: 28
            font.weight: Font.DemiBold
        }
        Text {
            width: parent.width
            visible: text !== ""
            wrapMode: Text.WordWrap
            text: root._menu && root._menu.sectionAbout !== "" ? Translation.tr(root._menu.sectionAbout) : ""
            color: Theme.widget.textColorDim
            font.family: root._sans
            font.pixelSize: Theme.widget.fontSize + 1
        }
    }

    Loader {
        id: section
        anchors { left: rule.right; leftMargin: 8; right: parent.right; top: head.bottom; topMargin: 18; bottom: parent.bottom }
        focus: true
        clip: true
        sourceComponent: root._menu ? root._menu.content : null
        onLoaded: section.forceActiveFocus()
    }
    Connections {
        target: section.item
        ignoreUnknownSignals: true
        function onDone(): void { root.done() }
    }
}
