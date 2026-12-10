pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls.Basic as QC

import qs.themes
import qs.services
import qs.modules.common

// WifiView — the networks in range, the strongest first, the one joined on top (NetworkPanel, view Wi-Fi).
// A click joins a network: a saved one at once, an open one at once, a secured one once its passphrase is
// typed under it. Below, a network that does not announce itself, by name.
Item {
    id: root

    // The network whose passphrase is being typed; NetworkMenu.askFor opens on one.
    property string _asking: NetworkMenu.askFor
    Component.onCompleted: NetworkMenu.askFor = ""

    property bool _hidden: false

    function _join(n: var): void {
        if (n.active) {
            WiFiService.disconnect()
            return
        }
        if (n.security === "none" || WiFiService.saved.includes(n.ssid)) {
            WiFiService.connect(n.ssid, "")
            root._asking = ""
            return
        }
        root._asking = root._asking === n.ssid ? "" : n.ssid
    }

    Row {
        id: header
        anchors { top: parent.top; left: parent.left }
        spacing: 6
        PillButton {
            glyph: "󰑐"
            text: WiFiService.scanning ? "Scanning…" : "Scan"
            onClicked: WiFiService.scan()
        }
        PillButton {
            glyph: "󰈉"
            text: "Hidden network…"
            on: root._hidden
            onClicked: root._hidden = !root._hidden
        }
    }
    Text {
        anchors { right: parent.right; verticalCenter: header.verticalCenter }
        text: WiFiService.connectingTo !== "" ? "󰔟  " + Translation.tr("Joining") + " " + WiFiService.connectingTo
            : WiFiService.connectError !== "" ? "󰀨  " + WiFiService.connectError : ""
        width: parent.width - header.width - 20
        horizontalAlignment: Text.AlignRight
        elide: Text.ElideRight
        color: WiFiService.connectError !== "" ? Theme.widget.colorCritical : Theme.widget.textColorDim
        font.family: Theme.widget.fontFamily
        font.pixelSize: Theme.widget.fontSizeSmall
    }

    // A hidden network: its name, its security, its passphrase.
    Column {
        id: hidden
        anchors { top: header.bottom; topMargin: root._hidden ? 10 : 0; left: parent.left; right: parent.right }
        visible: root._hidden
        height: root._hidden ? implicitHeight : 0
        spacing: 6
        property string security: "wpa2-psk"
        Row {
            spacing: 8
            Field { id: hiddenSsid; width: 220; label: "Network name" }
            Field { id: hiddenPass; width: 220; label: "Passphrase"; secret: true; visible: hidden.security !== "open" }
        }
        Row {
            spacing: 6
            Repeater {
                model: [["open", "Open"], ["wpa2-psk", "WPA2"], ["wpa3-psk", "WPA3"]]
                delegate: PillButton {
                    required property var modelData
                    text: modelData[1]
                    on: hidden.security === modelData[0]
                    onClicked: hidden.security = modelData[0]
                }
            }
            PillButton {
                glyph: "󰌘"
                text: "Join"
                enabled: hiddenSsid.text.trim() !== "" && (hidden.security === "open" || hiddenPass.text.length >= 8)
                onClicked: {
                    NetworkSettings.join(hiddenSsid.text.trim(), hidden.security, hidden.security === "open" ? "" : hiddenPass.text, true)
                    hiddenPass.text = ""
                    root._hidden = false
                }
            }
        }
    }

    QC.ScrollView {
        id: scroll
        anchors { top: hidden.bottom; topMargin: 10; left: parent.left; right: parent.right; bottom: parent.bottom }
        clip: true
        QC.ScrollBar.horizontal.policy: QC.ScrollBar.AlwaysOff

        Column {
            id: list
            width: scroll.availableWidth
            spacing: 2

            Text {
                visible: WiFiService.networks.length === 0
                text: WiFiService.scanning ? Translation.tr("Looking for networks…") : Translation.tr("No network in range")
                color: Theme.widget.textColorDim
                font.family: Theme.widget.fontFamily
                font.pixelSize: Theme.widget.fontSizeSmall
            }

            Repeater {
                model: WiFiService.networks
                delegate: Rectangle {
                    id: row
                    required property var modelData
                    readonly property var n: modelData
                    readonly property bool asking: root._asking === n.ssid
                    readonly property bool saved: WiFiService.saved.includes(n.ssid)

                    width: list.width - 8
                    height: rowColumn.implicitHeight + 12
                    radius: Theme.rounding.button * 2
                    color: n.active ? Qt.rgba(Theme.colors.primary.r, Theme.colors.primary.g, Theme.colors.primary.b, 0.12)
                         : asking ? Theme.launcher.searchBackground
                         : rowHover.containsMouse ? Theme.widget.hoverBackground : "transparent"

                    MouseArea {
                        id: rowHover
                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: root._join(row.n)
                    }

                    Column {
                        id: rowColumn
                        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 6; leftMargin: 10; rightMargin: 10 }
                        spacing: 6
                        Item {
                            width: parent.width
                            height: 26
                            Text {
                                id: bars
                                anchors { left: parent.left; verticalCenter: parent.verticalCenter }
                                width: 26
                                text: row.n.signal >= 75 ? "󰤨" : row.n.signal >= 50 ? "󰤥" : row.n.signal >= 25 ? "󰤢" : "󰤟"
                                color: row.n.active ? Theme.colors.primary : Theme.widget.textColorDim
                                font.family: Theme.widget.fontFamily
                                font.pixelSize: Theme.widget.fontSize
                            }
                            Text {
                                anchors { left: bars.right; leftMargin: 6; right: info.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
                                elide: Text.ElideRight
                                text: row.n.ssid
                                color: row.n.active ? Theme.colors.primary : Theme.widget.textColor
                                font.family: Theme.widget.fontFamily
                                font.pixelSize: Theme.widget.fontSizeSmall
                                font.bold: row.n.active
                            }
                            Text {
                                id: info
                                anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                                text: (row.n.active ? Translation.tr("Connected") + " · " : row.saved ? Translation.tr("Saved") + " · " : "")
                                      + row.n.signal + "%  " + (row.n.security === "none" ? "󰦞" : "󰌾 " + row.n.security.toUpperCase())
                                color: Theme.widget.textColorDim
                                font.family: Theme.widget.fontFamily
                                font.pixelSize: Theme.widget.fontSizeSmall - 1
                            }
                        }
                        // A secured network not saved: its passphrase.
                        Row {
                            visible: row.asking
                            spacing: 8
                            Field {
                                id: pass
                                width: 260
                                hint: Translation.tr("Passphrase")
                                secret: !show.on
                                onAccepted: if (pass.text.length >= 8) join.clicked()
                                Component.onCompleted: if (row.asking) pass.input.forceActiveFocus()
                            }
                            PillButton { id: show; glyph: "󰈈"; text: "Show"; onClicked: on = !on }
                            PillButton {
                                id: join
                                glyph: "󰌘"
                                text: "Join"
                                enabled: pass.text.length >= 8
                                onClicked: {
                                    WiFiService.connect(row.n.ssid, pass.text)
                                    pass.text = ""
                                    root._asking = ""
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
