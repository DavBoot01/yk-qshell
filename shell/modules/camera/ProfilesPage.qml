pragma ComponentBehavior: Bound

import QtQuick

import qs.themes
import qs.services
import qs.modules.common
import qs.modules.bluetooth
import qs.modules.network

// ProfilesPage — the profiles of the camera captured: its controls as they are now, saved under a name;
// each applied with one click, the one the camera holds now marked, and one of them, where it is marked so,
// given to the camera at every start — since a camera loses its controls when it is unplugged or the host
// restarts. A profile is for one camera, by its name.
Column {
    id: root

    spacing: 14

    property string _armed: ""

    Text {
        width: parent.width
        wrapMode: Text.WordWrap
        text: Translation.tr("The camera keeps what is set here while it stays plugged in: a call in Teams or any other program sees it. A profile saves it, to give it back with one click, or by itself at every start.")
        color: Theme.widget.textColorDim
        font.family: Theme.widget.fontFamily
        font.pixelSize: Theme.widget.fontSizeSmall - 1
    }

    // ── Save ──────────────────────────────────────────────────────────────────
    Caption { label: "Save the settings as they are" }
    Row {
        width: parent.width
        spacing: 6
        Field {
            id: nameField
            width: parent.width - saveButton.width - parent.spacing
            hint: Translation.tr("A name: Teams, evening, …")
            onAccepted: saveButton.clicked()
        }
        PillButton {
            id: saveButton
            anchors.verticalCenter: parent.verticalCenter
            glyph: "󰆓"
            text: CameraService.profiles.some(p => p.name === nameField.text.trim()) ? "Overwrite" : "Save"
            enabled: nameField.text.trim() !== "" && CameraService.controls.length > 0
            onClicked: {
                CameraService.saveProfile(nameField.text)
                nameField.text = ""
            }
        }
    }

    // ── The profiles ──────────────────────────────────────────────────────────
    Caption { label: "Profiles of this camera" }
    Column {
        width: parent.width
        spacing: 4
        Repeater {
            model: CameraService.profiles
            delegate: Rectangle {
                id: row
                required property var modelData
                readonly property bool _inUse: CameraService.inUse(modelData)
                width: parent.width
                height: 48
                radius: Theme.rounding.button
                color: row._inUse ? Theme.widget.activeBackground : Theme.widget.subtleBackground

                Column {
                    anchors { left: parent.left; leftMargin: 12; right: actions.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
                    spacing: 1
                    Text {
                        width: parent.width
                        text: row.modelData.name
                        color: Theme.widget.textColor
                        font.family: Theme.widget.fontFamily
                        font.pixelSize: Theme.widget.fontSizeSmall
                        font.bold: row._inUse
                        elide: Text.ElideRight
                    }
                    Text {
                        width: parent.width
                        text: [Object.keys(row.modelData.controls).length + " " + Translation.tr("controls"),
                               row._inUse ? Translation.tr("in use") : "",
                               row.modelData.atLogin ? Translation.tr("given at every start") : ""].filter(s => s).join("  ·  ")
                        color: Theme.widget.textColorDim
                        font.family: Theme.widget.fontFamily
                        font.pixelSize: Theme.widget.fontSizeSmall - 1
                        elide: Text.ElideRight
                    }
                }

                Row {
                    id: actions
                    anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
                    spacing: 4
                    PillButton {
                        glyph: "󰐊"
                        text: "Apply"
                        enabled: CameraService.busy === ""
                        onClicked: CameraService.applyProfile(row.modelData.name)
                    }
                    PillButton {
                        glyph: row.modelData.atLogin ? "󰓎" : "󰓒"
                        on: row.modelData.atLogin
                        onClicked: CameraService.setAtLogin(row.modelData.name, !row.modelData.atLogin)
                    }
                    PillButton {
                        glyph: "󰆴"
                        danger: root._armed === row.modelData.name
                        text: root._armed === row.modelData.name ? "Click again" : ""
                        onClicked: {
                            if (root._armed !== row.modelData.name) {
                                root._armed = row.modelData.name
                                return
                            }
                            root._armed = ""
                            CameraService.removeProfile(row.modelData.name)
                        }
                    }
                }
            }
        }
        Text {
            visible: CameraService.profiles.length === 0
            width: parent.width
            wrapMode: Text.WordWrap
            text: Translation.tr("No profile for this camera yet")
            color: Theme.widget.textColorDim
            font.family: Theme.widget.fontFamily
            font.pixelSize: Theme.widget.fontSizeSmall
        }
    }

    Text {
        width: parent.width
        wrapMode: Text.WordWrap
        text: "󰓎  " + Translation.tr("marks the profile given to the camera at every start of the shell's application: one for each camera")
        color: Theme.widget.textColorDim
        font.family: Theme.widget.fontFamily
        font.pixelSize: Theme.widget.fontSizeSmall - 1
    }
}
