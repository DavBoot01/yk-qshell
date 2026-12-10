pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls.Basic as QC

import qs.themes
import qs.services

// ActivityView — what the manager said lately, the newest first; or, with `permissions`, what this account
// may do with it, as polkit says (NetworkPanel, views Activity and Permissions).
Item {
    id: root

    property bool permissions: false

    function _time(at: real): string {
        return Qt.formatTime(new Date(at), "hh:mm:ss")
    }

    QC.ScrollView {
        id: scroll
        anchors.fill: parent
        clip: true
        QC.ScrollBar.horizontal.policy: QC.ScrollBar.AlwaysOff

        Column {
            id: list
            width: scroll.availableWidth
            spacing: 4

            Text {
                visible: root.permissions ? NetworkSettings.permissions.length === 0 : NetworkSettings.activity.length === 0
                width: list.width
                wrapMode: Text.WordWrap
                text: root.permissions ? Translation.tr("The manager says nothing of this account's permissions")
                    : Translation.tr("Nothing yet: connections made and lost, and commands that ran long, show here as they happen")
                color: Theme.widget.textColorDim
                font.family: Theme.widget.fontFamily
                font.pixelSize: Theme.widget.fontSizeSmall
            }

            Repeater {
                model: root.permissions ? [] : NetworkSettings.activity
                delegate: Row {
                    id: entry

                    required property var modelData
                    spacing: 10
                    Text {
                        text: root._time(entry.modelData.at)
                        color: Theme.widget.textColorDim
                        font.family: Theme.widget.fontFamily
                        font.pixelSize: Theme.widget.fontSizeSmall - 1
                    }
                    Text {
                        width: list.width - 90
                        wrapMode: Text.WordWrap
                        text: entry.modelData.line
                        color: (typeof entry.modelData.severity === "number" && entry.modelData.severity >= 50) ? Theme.widget.colorWarn : Theme.widget.textColor
                        font.family: Theme.widget.fontFamily
                        font.pixelSize: Theme.widget.fontSizeSmall
                    }
                }
            }

            Repeater {
                model: root.permissions ? NetworkSettings.permissions : []
                delegate: Item {
                    id: permission

                    required property var modelData
                    width: list.width - 8
                    height: 22
                    Text {
                        anchors { left: parent.left; verticalCenter: parent.verticalCenter }
                        width: parent.width - 90
                        elide: Text.ElideRight
                        text: permission.modelData.action.replace("org.freedesktop.NetworkManager.", "")
                        color: Theme.widget.textColor
                        font.family: Theme.widget.fontFamily
                        font.pixelSize: Theme.widget.fontSizeSmall
                    }
                    Text {
                        anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                        text: permission.modelData.result === "yes" ? "󰄬  " + Translation.tr("allowed")
                            : permission.modelData.result === "auth" ? "󰌾  " + Translation.tr("asks a password")
                            : "󰅖  " + Translation.tr("refused")
                        color: permission.modelData.result === "yes" ? Theme.colors.primary : permission.modelData.result === "auth" ? Theme.widget.colorWarn : Theme.widget.colorCritical
                        font.family: Theme.widget.fontFamily
                        font.pixelSize: Theme.widget.fontSizeSmall
                    }
                }
            }
        }
    }
}
