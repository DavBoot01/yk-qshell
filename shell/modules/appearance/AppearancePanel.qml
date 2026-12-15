pragma ComponentBehavior: Bound

import QtQuick
import Quickshell

import qs.themes
import qs.services
import qs.widgets

// AppearancePanel — the choices of Appearance, a card each: what it sets, a line on it, and its control.
//
//   Workspaces per row   the bar's workspaces in rows: at most so many in a row (Segments), all in one
//   Size on each monitor how many times its size the shell is drawn, by monitor: − and + by 5%, a click on
//                        the figure back to 100%. It takes a moment after the last click: the buttons would
//                        move from under the cursor as the settings change size with it
FocusScope {
    id: root

    signal done()

    focus: true

    readonly property real preferredWidth: 720
    readonly property real preferredHeight: 520

    Keys.onPressed: event => {
        if (event.key === Qt.Key_Escape) {
            root.done()
            event.accepted = true
        }
    }

    readonly property string _sans: Theme.glass.enabled ? Theme.glass.sans : Theme.widget.fontFamily

    Column {
        width: parent.width
        spacing: 12

        Text {
            text: Translation.tr("The bar").toUpperCase()
            color: Theme.widget.textColorDim
            font.family: root._sans
            font.pixelSize: Theme.widget.fontSizeSmall
            font.bold: true
            font.letterSpacing: 0.8
        }

        Card {
            width: parent.width
            padding: 18

            Item {
                width: parent.width
                height: Math.max(words.implicitHeight, perRow.implicitHeight)

                Column {
                    id: words
                    anchors { left: parent.left; right: perRow.left; rightMargin: 20; verticalCenter: parent.verticalCenter }
                    spacing: 4
                    Text {
                        width: parent.width
                        text: Translation.tr("Workspaces per row")
                        color: Theme.widget.textColor
                        font.family: root._sans
                        font.pixelSize: Theme.widget.fontSize + 1
                        font.bold: true
                    }
                    Text {
                        width: parent.width
                        wrapMode: Text.WordWrap
                        text: Translation.tr("At most so many in a row, the rest in the rows below; the squares shrink to fit the bar.")
                        color: Theme.widget.textColorDim
                        font.family: root._sans
                        font.pixelSize: Theme.widget.fontSizeSmall + 1
                    }
                }

                Segments {
                    id: perRow
                    anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                    options: [
                        { "id": 0, "label": "All" },
                        { "id": 2, "label": "2" },
                        { "id": 3, "label": "3" },
                        { "id": 4, "label": "4" },
                        { "id": 5, "label": "5" },
                        { "id": 6, "label": "6" }
                    ]
                    current: Appearance.desktopsPerRow
                    onChosen: id => Appearance.setDesktopsPerRow(id)
                }
            }
        }

        Text {
            topPadding: 10
            text: Translation.tr("Monitors").toUpperCase()
            color: Theme.widget.textColorDim
            font.family: root._sans
            font.pixelSize: Theme.widget.fontSizeSmall
            font.bold: true
            font.letterSpacing: 0.8
        }

        Card {
            width: parent.width
            padding: 18

            Column {
                width: parent.width
                spacing: 14

                Column {
                    width: parent.width
                    spacing: 4
                    Text {
                        width: parent.width
                        text: Translation.tr("Size on each monitor")
                        color: Theme.widget.textColor
                        font.family: root._sans
                        font.pixelSize: Theme.widget.fontSize + 1
                        font.bold: true
                    }
                    Text {
                        width: parent.width
                        wrapMode: Text.WordWrap
                        text: Translation.tr("The bar, the panels, the bubbles and the notifications: larger where they look small, as on a 4K monitor. A click on the figure: back to 100%.")
                        color: Theme.widget.textColorDim
                        font.family: root._sans
                        font.pixelSize: Theme.widget.fontSizeSmall + 1
                    }
                }

                Repeater {
                    model: Quickshell.screens
                    delegate: Item {
                        id: monitor
                        required property ShellScreen modelData
                        // The figure shown: what is being chosen, then what is.
                        property real chosen: 0
                        readonly property real by: monitor.chosen > 0 ? monitor.chosen : Appearance.scale(monitor.modelData)
                        width: parent.width
                        height: 28

                        function step(n: int): void {
                            // To the next multiple of 5%.
                            monitor.choose((Math.round(monitor.by * 20) + n) / 20)
                        }
                        function choose(by: real): void {
                            monitor.chosen = Math.max(Appearance.scaleMin, Math.min(Appearance.scaleMax, by))
                            settle.restart()
                        }
                        function apply(): void {
                            if (monitor.chosen <= 0)
                                return
                            Appearance.setScale(monitor.modelData, monitor.chosen)
                            monitor.chosen = 0
                        }
                        Timer {
                            id: settle
                            interval: 700
                            onTriggered: monitor.apply()
                        }
                        // The settings closed before it settled.
                        Component.onDestruction: monitor.apply()

                        Text {
                            anchors { left: parent.left; right: knobs.left; rightMargin: 20; verticalCenter: parent.verticalCenter }
                            elide: Text.ElideRight
                            text: monitor.modelData.name + "  ·  " + [monitor.modelData.model,
                                monitor.modelData.width + "×" + monitor.modelData.height].filter(t => t).join("  ·  ")
                            color: Theme.widget.textColor
                            font.family: root._sans
                            font.pixelSize: Theme.widget.fontSize
                        }
                        Row {
                            id: knobs
                            anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                            spacing: 4
                            Knob {
                                text: "−"
                                live: monitor.by > Appearance.scaleMin
                                onHit: monitor.step(-1)
                            }
                            Knob {
                                width: 64
                                text: Math.round(monitor.by * 100) + "%"
                                chosen: monitor.by !== 1
                                onHit: monitor.choose(1)
                            }
                            Knob {
                                text: "+"
                                live: monitor.by < Appearance.scaleMax
                                onHit: monitor.step(1)
                            }
                        }
                    }
                }
            }
        }
    }
}
