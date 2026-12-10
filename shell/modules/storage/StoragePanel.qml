pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls.Basic as QC

import qs.themes
import qs.services
import qs.widgets

// StoragePanel — the host's storage, in the middle of the screen (StorageMenu, contentId "storage"), as a
// desktop's disks tool has it, in three views:
//
//   Drives   the drives plugged in first, then the host's own, then the rest — loops with a file behind
//            them: each with its volumes, where they are mounted and how full they are; open, mount,
//            unmount, unlock and lock a volume, eject or safely remove a drive, format a volume of one
//            that is plugged in
//   Space    every filesystem mounted from a block device, the fullest first
//   Health   every drive's own report, SMART's or NVMe's: whether it passes, its temperature, its hours,
//            its bad sectors
//
// What the system runs on is shown and never changed. Everything comes from StorageService, from the Plugin
// storage; while the manager is open the free space flows. Tab and Shift+Tab, or 1 to 3, turn the view;
// Esc closes.
FocusScope {
    id: root

    // Done here (a choice made, an action that leaves): whoever shows it closes it.
    signal done()
    focus: true

    readonly property real preferredWidth: 720
    readonly property real preferredHeight: Math.max(380, Math.min(720, scroll.y + list.implicitHeight + 8))

    readonly property var _removable: StorageService.drives.filter(d => StorageService.isRemovable(d))
    readonly property var _fixed: StorageService.drives.filter(d => !StorageService.isRemovable(d))
    readonly property var _filesystems: StorageService.filesystems.slice().sort((a, b) => a.free_percent - b.free_percent)
    property var _health: []
    property bool _healthRead: false

    readonly property var _views: [
        { "id": "drives", "icon": "󰋊", "label": "Drives", "count": StorageService.drives.length },
        { "id": "space",  "icon": "󰆼", "label": "Space",  "count": 0,
          "alert": StorageService.filesystems.some(f => f.free_percent < 10) },
        { "id": "health", "icon": "󰓙", "label": "Health", "count": 0,
          "alert": StorageService.drives.some(d => d.failing) }
    ]

    function _readHealth(): void {
        StorageService.health(h => {
            root._health = h
            root._healthRead = true
        })
    }

    Component.onCompleted: StorageService.usageWanted = true
    Component.onDestruction: StorageService.usageWanted = false

    onVisibleChanged: if (visible && StorageMenu.view === "health") root._readHealth()
    Connections {
        target: StorageMenu
        function onViewChanged(): void { if (StorageMenu.view === "health") root._readHealth() }
    }

    Keys.onPressed: event => {
        if (event.key === Qt.Key_Tab) StorageMenu.view = tabs.turned(1)
        else if (event.key === Qt.Key_Backtab) StorageMenu.view = tabs.turned(-1)
        else if (event.key >= Qt.Key_1 && event.key <= Qt.Key_3) StorageMenu.view = root._views[event.key - Qt.Key_1].id
        else if (event.key === Qt.Key_Escape) root.done()
        else return
        event.accepted = true
    }

    ViewTabs {
        id: tabs
        anchors { top: parent.top; horizontalCenter: parent.horizontalCenter }
        views: root._views
        current: StorageMenu.view
        onChosen: id => StorageMenu.view = id
    }

    Banner {
        id: banner
        anchors { top: tabs.bottom; topMargin: visible ? 10 : 0; left: parent.left; right: parent.right }
        level: StorageService.lastError !== "" || StorageService.error !== "" ? 2 : 0
        glyph: level === 2 ? "󰀨" : "󰄬"
        text: StorageService.lastError || StorageService.error || StorageService.lastDone
    }

    QC.ScrollView {
        id: scroll
        anchors { top: banner.bottom; topMargin: 12; left: parent.left; right: parent.right; bottom: parent.bottom }
        clip: true
        QC.ScrollBar.horizontal.policy: QC.ScrollBar.AlwaysOff

        Column {
            id: list
            width: scroll.availableWidth
            spacing: 8

            // ── Drives ────────────────────────────────────────────────────────
            Caption {
                visible: StorageMenu.view === "drives" && root._removable.length > 0
                label: "Plugged in"
            }
            Repeater {
                model: StorageMenu.view === "drives" ? root._removable : []
                delegate: DriveCard {
                    required property var modelData
                    width: list.width
                    drive: modelData
                }
            }
            Caption {
                visible: StorageMenu.view === "drives" && root._fixed.length > 0
                label: "This computer"
            }
            Repeater {
                model: StorageMenu.view === "drives" ? root._fixed : []
                delegate: DriveCard {
                    required property var modelData
                    width: list.width
                    drive: modelData
                }
            }
            Caption {
                visible: StorageMenu.view === "drives" && StorageService.others.length > 0
                label: "Other devices"
            }
            Repeater {
                model: StorageMenu.view === "drives" ? StorageService.others : []
                delegate: VolumeRow {
                    required property var modelData
                    width: list.width
                    volume: modelData
                }
            }

            // ── Space ─────────────────────────────────────────────────────────
            Repeater {
                model: StorageMenu.view === "space" ? root._filesystems : []
                delegate: Rectangle {
                    id: fsCard
                    required property var modelData
                    width: list.width
                    height: fsColumn.implicitHeight + 20
                    radius: Theme.rounding.button
                    color: Theme.widget.subtleBackground

                    Column {
                        id: fsColumn
                        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 10 }
                        spacing: 6
                        Row {
                            width: parent.width
                            Text {
                                width: parent.width - pct.width
                                text: "󰉋  " + fsCard.modelData.mountpoints.join(", ")
                                color: Theme.widget.textColor
                                font.family: Theme.widget.fontFamily
                                font.pixelSize: Theme.widget.fontSize
                                font.bold: true
                                elide: Text.ElideRight
                            }
                            Text {
                                id: pct
                                text: Format.percent(100 - fsCard.modelData.free_percent) + " " + Translation.tr("used")
                                color: fsCard.modelData.free_percent < 10 ? Theme.widget.colorCritical : Theme.widget.textColorDim
                                font.family: Theme.widget.fontFamily
                                font.pixelSize: Theme.widget.fontSizeSmall
                            }
                        }
                        Meter {
                            width: parent.width
                            height: 8
                            value: fsCard.modelData.used / Math.max(1, fsCard.modelData.total)
                            warn: 0.85
                            critical: 0.9
                        }
                        Text {
                            width: parent.width
                            text: [Format.bytes(fsCard.modelData.free) + " " + Translation.tr("free of") + " " + Format.bytes(fsCard.modelData.total),
                                   fsCard.modelData.fstype, fsCard.modelData.device,
                                   fsCard.modelData.read_only ? Translation.tr("read-only") : ""].filter(s => s).join("  ·  ")
                            color: Theme.widget.textColorDim
                            font.family: Theme.widget.fontFamily
                            font.pixelSize: Theme.widget.fontSizeSmall
                            elide: Text.ElideRight
                        }
                    }
                }
            }

            // ── Health ────────────────────────────────────────────────────────
            Item {
                visible: StorageMenu.view === "health"
                width: list.width
                height: 28
                PillButton {
                    anchors.right: parent.right
                    glyph: "󰑓"
                    text: "Read again"
                    onClicked: root._readHealth()
                }
            }
            Repeater {
                model: StorageMenu.view === "health" ? root._health : []
                delegate: Rectangle {
                    id: hCard
                    required property var modelData
                    readonly property var _drive: StorageService.drive(modelData.drive)
                    readonly property bool _bad: modelData.passed === false || (modelData.bad_sectors ?? 0) > 0

                    width: list.width
                    height: hColumn.implicitHeight + 20
                    radius: Theme.rounding.button
                    color: Theme.widget.subtleBackground
                    border.width: _bad ? 1 : 0
                    border.color: Theme.widget.colorCritical

                    Column {
                        id: hColumn
                        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 10 }
                        spacing: 6
                        Row {
                            spacing: 10
                            Text {
                                text: !hCard.modelData.available ? "󰋗" : hCard._bad ? "󰀨" : "󰄬"
                                color: !hCard.modelData.available ? Theme.widget.textColorDim : hCard._bad ? Theme.widget.colorCritical : Theme.colors.primary
                                font.family: Theme.widget.fontFamily
                                font.pixelSize: Theme.widget.fontSizeLarge
                            }
                            Column {
                                spacing: 2
                                Text {
                                    text: hCard._drive ? [hCard._drive.vendor, hCard._drive.model].filter(s => s).join(" ") : hCard.modelData.drive
                                    color: Theme.widget.textColor
                                    font.family: Theme.widget.fontFamily
                                    font.pixelSize: Theme.widget.fontSize
                                    font.bold: true
                                }
                                Text {
                                    text: !hCard.modelData.available ? hCard.modelData.reason || Translation.tr("No report")
                                        : hCard._bad ? Translation.tr("The drive reports trouble: copy what matters off it")
                                        : Translation.tr("The drive reports itself healthy")
                                    color: hCard._bad ? Theme.widget.colorCritical : Theme.widget.textColorDim
                                    font.family: Theme.widget.fontFamily
                                    font.pixelSize: Theme.widget.fontSizeSmall
                                }
                            }
                        }
                        Flow {
                            visible: hCard.modelData.available
                            width: parent.width
                            spacing: 18
                            Repeater {
                                model: [
                                    { "k": "Report", "v": (hCard.modelData.source ?? "").toUpperCase() },
                                    { "k": "Temperature", "v": hCard.modelData.temperature_c != null ? Math.round(hCard.modelData.temperature_c) + " °C" : "" },
                                    { "k": "Powered on", "v": hCard.modelData.power_on_hours != null ? hCard.modelData.power_on_hours + " h" : "" },
                                    { "k": "Bad sectors", "v": hCard.modelData.bad_sectors != null ? String(hCard.modelData.bad_sectors) : "" }
                                ].filter(f => f.v !== "")
                                delegate: Column {
                                    required property var modelData
                                    spacing: 1
                                    Text {
                                        text: Translation.tr(parent.modelData.k)
                                        color: Theme.widget.textColorDim
                                        font.family: Theme.widget.fontFamily
                                        font.pixelSize: Theme.widget.fontSizeSmall - 1
                                    }
                                    Text {
                                        text: parent.modelData.v
                                        color: Theme.widget.textColor
                                        font.family: Theme.widget.fontFamily
                                        font.pixelSize: Theme.widget.fontSize
                                    }
                                }
                            }
                        }
                    }
                }
            }

            Text {
                visible: StorageMenu.view === "health" && root._healthRead && root._health.length === 0
                    || !StorageService.ready
                width: list.width
                horizontalAlignment: Text.AlignHCenter
                topPadding: 40
                text: !StorageService.ready ? Translation.tr("Reading the drives…") : Translation.tr("No drive reports its health")
                color: Theme.widget.textColorDim
                font.family: Theme.widget.fontFamily
                font.pixelSize: Theme.widget.fontSize
            }
        }
    }
}
