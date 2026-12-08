pragma ComponentBehavior: Bound

import QtQuick

import qs.themes
import qs.services
import qs.modules.common
import qs.modules.bluetooth
import qs.modules.network

// FormatCard — a volume of a removable drive formatted anew, as the Plugin wants it done: the filesystem and
// the label chosen, the plan asked and shown — what will be erased, and what stands in the way — and only
// then the command, carrying the plan's digest, which a change since the plan refuses. The last button asks
// twice: what is on the volume is gone.
Rectangle {
    id: root

    required property var volume

    signal done()

    property string fstype: "exfat"
    property string label: ""
    property var _plan: null
    property string _why: ""
    property bool _sure: false

    readonly property var _types: [
        { "key": "exfat", "text": "exFAT", "hint": "any system, large files" },
        { "key": "vfat",  "text": "FAT32", "hint": "any system, files under 4 GiB" },
        { "key": "ntfs",  "text": "NTFS",  "hint": "Windows" },
        { "key": "ext4",  "text": "ext4",  "hint": "Linux" },
        { "key": "btrfs", "text": "Btrfs", "hint": "Linux, snapshots" }
    ]

    function _ask(): void {
        root._plan = null
        root._why = ""
        root._sure = false
        StorageService.plan("format", root.volume.path, { "fstype": root.fstype, "label": root.label }, (p, why) => {
            root._plan = p
            root._why = why
        })
    }

    onFstypeChanged: root._plan = null
    onLabelChanged: root._plan = null
    onVisibleChanged: if (visible) { root._plan = null; root._sure = false; labelField.text = root.volume.label ?? "" }

    implicitHeight: column.implicitHeight + 20
    radius: Theme.rounding.button
    color: Qt.rgba(Theme.widget.colorCritical.r, Theme.widget.colorCritical.g, Theme.widget.colorCritical.b, 0.08)
    border.width: 1
    border.color: Qt.rgba(Theme.widget.colorCritical.r, Theme.widget.colorCritical.g, Theme.widget.colorCritical.b, 0.35)

    Column {
        id: column
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 10 }
        spacing: 8

        Text {
            text: "󰃢  " + Translation.tr("Format") + " " + root.volume.path
            color: Theme.widget.textColor
            font.family: Theme.widget.fontFamily
            font.pixelSize: Theme.widget.fontSize
            font.bold: true
        }

        Flow {
            width: parent.width
            spacing: 6
            Repeater {
                model: root._types
                delegate: PillButton {
                    required property var modelData
                    text: modelData.text
                    on: root.fstype === modelData.key
                    onClicked: root.fstype = modelData.key
                }
            }
        }
        Text {
            text: Translation.tr((root._types.find(t => t.key === root.fstype) ?? {}).hint ?? "")
            color: Theme.widget.textColorDim
            font.family: Theme.widget.fontFamily
            font.pixelSize: Theme.widget.fontSizeSmall
        }

        Field {
            id: labelField
            width: parent.width
            label: "Label"
            hint: Translation.tr("none")
            onTextChanged: root.label = text
            onAccepted: root._ask()
        }

        // The plan, as the Plugin wrote it.
        Text {
            visible: root._plan !== null
            width: parent.width
            text: root._plan ? root._plan.text : ""
            color: Theme.widget.textColor
            font.family: Theme.widget.fontFamily
            font.pixelSize: Theme.widget.fontSizeSmall
            wrapMode: Text.WordWrap
        }
        Banner {
            width: parent.width
            level: 2
            text: root._why !== "" ? root._why
                : root._plan && (root._plan.blockers ?? []).length > 0 ? root._plan.blockers.join(" · ")
                : root._plan && !root._plan.allowed ? Translation.tr("The application does not allow this device to be formatted")
                : ""
        }

        Row {
            spacing: 6
            PillButton {
                text: "Cancel"
                onClicked: root.done()
            }
            PillButton {
                visible: root._plan === null
                glyph: "󰈈"
                text: "Show what will happen"
                on: true
                onClicked: root._ask()
            }
            PillButton {
                visible: root._plan !== null
                danger: true
                enabled: root._plan !== null && root._plan.allowed && (root._plan.blockers ?? []).length === 0
                glyph: "󰃢"
                text: root._sure ? "Click again: everything on it is erased" : "Format"
                onClicked: {
                    if (!root._sure) {
                        root._sure = true
                        return
                    }
                    StorageService.format(root.volume.path, root.fstype, root.label, root._plan.digest)
                    root.done()
                }
            }
        }
    }
}
