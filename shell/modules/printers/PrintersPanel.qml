pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls.Basic as QC

import qs.themes
import qs.services
import qs.widgets

// PrintersPanel — the printers and their queue, in the middle of the screen (PrintersMenu, contentId
// "printers"), in two views:
//
//   Printers  every printer CUPS knows: its state, what it says (out of paper, toner low, stopped), where
//             it is and how it is reached; made the default, a test page printed, stopped and started
//   Jobs      the jobs waiting or printing, each cancelled, or every job of a printer
//
// Everything comes from PrintersService, from the Plugin printers. Tab and Shift+Tab turn the view; Esc
// closes.
FocusScope {
    id: root

    // Done here (a choice made, an action that leaves): whoever shows it closes it.
    signal done()
    focus: true

    readonly property real preferredWidth: 720
    readonly property real preferredHeight: 560

    readonly property var _views: [
        { "id": "printers", "icon": "󰐪", "label": "Printers", "count": PrintersService.printers.length },
        { "id": "jobs", "icon": "󰈙", "label": "Jobs", "count": PrintersService.jobs.length }
    ]

    Keys.onPressed: event => {
        if (event.key === Qt.Key_Tab) PrintersMenu.view = tabs.turned(1)
        else if (event.key === Qt.Key_Backtab) PrintersMenu.view = tabs.turned(-1)
        else if (event.key === Qt.Key_Escape) root.done()
        else return
        event.accepted = true
    }

    ViewTabs {
        id: tabs
        anchors { top: parent.top; horizontalCenter: parent.horizontalCenter }
        views: root._views
        current: PrintersMenu.view
        onChosen: id => PrintersMenu.view = id
    }

    Banner {
        id: banner
        anchors { top: tabs.bottom; topMargin: 10; left: parent.left; right: parent.right }
        level: PrintersService.lastError !== "" || (PrintersService.ready && !PrintersService.running) ? 2 : 0
        glyph: level === 2 ? "󰀨" : "󰄬"
        text: PrintersService.lastError || PrintersService.lastDone
            || (PrintersService.ready && !PrintersService.running ? Translation.tr("CUPS is not running") : "")
    }

    QC.ScrollView {
        id: scroll
        anchors { top: banner.bottom; topMargin: 10; left: parent.left; right: parent.right; bottom: parent.bottom }
        clip: true
        QC.ScrollBar.horizontal.policy: QC.ScrollBar.AlwaysOff

        Column {
            id: list
            width: scroll.availableWidth - 10
            spacing: 6

            Repeater {
                model: PrintersMenu.view === "printers" ? PrintersService.printers : []
                delegate: Rectangle {
                    id: card
                    required property var modelData
                    readonly property var p: modelData
                    readonly property var _worst: (p.troubles ?? []).reduce((a, t) => Math.max(a, t.severity), 0)
                    width: list.width
                    height: cardColumn.implicitHeight + 20
                    radius: 10
                    color: Theme.widget.subtleBackground
                    border.width: card.p.default ? 1 : 0
                    border.color: Theme.colors.primary

                    Column {
                        id: cardColumn
                        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 10 }
                        spacing: 6
                        Row {
                            spacing: 10
                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: "󰐪"
                                color: card._worst >= 40 ? Theme.widget.colorCritical : card._worst >= 30 ? Theme.widget.colorWarn : Theme.colors.primary
                                font.family: Theme.widget.fontFamily
                                font.pixelSize: 22
                            }
                            Column {
                                anchors.verticalCenter: parent.verticalCenter
                                Text {
                                    text: (card.p.description || card.p.name) + (card.p.default ? "  ·  " + Translation.tr("default") : "")
                                    color: Theme.widget.textColor
                                    font.family: Theme.widget.fontFamily
                                    font.pixelSize: Theme.widget.fontSize
                                    font.bold: true
                                }
                                Text {
                                    text: Translation.tr(card.p.state === "printing" ? "Printing" : card.p.state === "stopped" ? "Stopped" : "Ready")
                                        + (card.p.accepting ? "" : "  ·  " + Translation.tr("not taking jobs"))
                                        + (card.p.location ? "  ·  " + card.p.location : "")
                                        + "  ·  " + card.p.device
                                    color: Theme.widget.textColorDim
                                    font.family: Theme.widget.fontFamily
                                    font.pixelSize: Theme.widget.fontSizeSmall
                                }
                            }
                        }
                        Repeater {
                            model: card.p.troubles ?? []
                            delegate: Text {
                                required property var modelData
                                text: (modelData.severity >= 40 ? "󰀨  " : "󰀦  ") + Translation.tr(modelData.text)
                                color: modelData.severity >= 40 ? Theme.widget.colorCritical : Theme.widget.colorWarn
                                font.family: Theme.widget.fontFamily
                                font.pixelSize: Theme.widget.fontSizeSmall
                            }
                        }
                        Flow {
                            width: parent.width
                            spacing: 6
                            PillButton {
                                visible: !card.p.default
                                glyph: "󰓎"
                                text: "Make default"
                                onClicked: PrintersService.setDefault(card.p.name)
                            }
                            PillButton {
                                glyph: "󰐪"
                                text: "Test page"
                                enabled: card.p.accepting
                                onClicked: PrintersService.testPage(card.p.name)
                            }
                            PillButton {
                                glyph: card.p.state === "stopped" ? "󰐊" : "󰏤"
                                text: card.p.state === "stopped" ? "Start" : "Stop"
                                onClicked: PrintersService.setEnabled(card.p.name, card.p.state === "stopped")
                            }
                            PillButton {
                                visible: PrintersService.jobs.some(j => j.printer === card.p.name)
                                glyph: "󰜺"
                                text: "Cancel its jobs"
                                danger: true
                                onClicked: PrintersService.cancelAll(card.p.name)
                            }
                        }
                    }
                }
            }

            Repeater {
                model: PrintersMenu.view === "jobs" ? PrintersService.jobs : []
                delegate: Rectangle {
                    id: job
                    required property var modelData
                    width: list.width
                    height: 40
                    radius: Theme.rounding.card
                    color: Theme.widget.subtleBackground
                    Text {
                        anchors { left: parent.left; leftMargin: 12; verticalCenter: parent.verticalCenter }
                        text: "󰈙  " + job.modelData.id + "  ·  " + job.modelData.user + "  ·  " + Format.bytes(job.modelData.size)
                            + "  ·  " + job.modelData.submitted
                            + (PrintersService.printers.some(p => p.job === job.modelData.id) ? "  ·  " + Translation.tr("printing") : "")
                        color: Theme.widget.textColor
                        font.family: Theme.widget.fontFamily
                        font.pixelSize: Theme.widget.fontSizeSmall
                    }
                    PillButton {
                        anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
                        glyph: "󰜺"
                        text: "Cancel"
                        danger: true
                        onClicked: PrintersService.cancel(job.modelData.id)
                    }
                }
            }

            Text {
                visible: PrintersService.running && (PrintersMenu.view === "printers" ? PrintersService.printers.length === 0 : PrintersService.jobs.length === 0)
                width: list.width
                horizontalAlignment: Text.AlignHCenter
                topPadding: 40
                text: PrintersMenu.view === "printers" ? Translation.tr("No printer") : Translation.tr("Nothing to print")
                color: Theme.widget.textColorDim
                font.family: Theme.widget.fontFamily
                font.pixelSize: Theme.widget.fontSize
            }
        }
    }
}
