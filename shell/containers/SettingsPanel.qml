pragma ComponentBehavior: Bound

import QtQuick

import qs.themes
import qs.services

// SettingsPanel — the settings, in CenterOverlay (contentId "settings"): the managers that set things up
// (PanelManager.sections, each a CenterMenu with a `section`), listed by group in a column, beside the
// one shown. A click on one opens it as its own opener would (its `open()`); its view is the manager's
// panel, as it was on its own, and its `done()` closes the settings.
FocusScope {
    id: root

    signal done()

    focus: true

    readonly property real _sideWidth: 210
    readonly property color _soft: Theme.glass.enabled ? Theme.glass.textSoft : Theme.widget.textColor
    readonly property Item _shown: section.item
    readonly property real preferredWidth: root._sideWidth + 1 + 16
        + Math.max(860, root._shown && root._shown.preferredWidth ? root._shown.preferredWidth : 0)
    readonly property real preferredHeight: Math.max(660, root._shown && root._shown.preferredHeight ? root._shown.preferredHeight : 0)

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

            Text {
                width: parent.width
                leftPadding: 10
                bottomPadding: 10
                text: Translation.tr("Settings")
                color: Theme.widget.textColor
                font.family: Theme.glass.enabled ? Theme.glass.sans : Theme.widget.fontFamily
                font.pixelSize: Theme.widget.fontSize + 5
                font.bold: true
            }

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
                            height: 38

                            Rectangle {
                                anchors.fill: parent
                                radius: Theme.glass.enabled ? Theme.glass.radiusChip : Theme.rounding.button
                                color: entry.current ? Theme.widget.activeBackground
                                     : entryMouse.containsMouse ? Theme.widget.hoverBackground : "transparent"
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
    Loader {
        id: section
        anchors { left: rule.right; leftMargin: 8; right: parent.right; top: parent.top; bottom: parent.bottom }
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
