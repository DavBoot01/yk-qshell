pragma ComponentBehavior: Bound

import QtQuick

import qs.themes
import qs.services
import qs.widgets
import qs.modules.files

// NetworkPanel — the network manager, in the middle of the screen (NetworkMenu, contentId "network"), as
// NetworkManager's own tools have it (nm-connection-editor, nmtui), in six views:
//
//   Devices      every device the manager knows, whatever its kind — Wi-Fi, Ethernet, bridges, tunnels,
//                WireGuard, Bluetooth, modems — with its state and the profile on it; opened, its addresses,
//                driver and MTU, and its actions: bring it up, take it down, an Ethernet's IPv4. Above them,
//                the radios — networking, Wi-Fi, mobile broadband — and what the host reaches
//   Wi-Fi        the networks in range: a click joins one, asking its passphrase where it needs one; a
//                hidden network by name
//   Profiles     every saved profile, the active first — a VPN's file imported from the picker —: opened, its settings as the manager holds them,
//                and what can be changed of it — its name, whether and how eagerly it connects on its own,
//                whether it is metered, IPv6, a Wi-Fi's passphrase — then activate, deactivate, forget
//   Hotspot      the host as an access point
//   Activity     what the manager said lately: connected, disconnected, a command's end
//   Permissions  what this account may do with the manager, as polkit says
//
// Everything comes from NetworkSettings and WiFiService, from the Plugin network; while the manager is open
// the devices flow, and the Wi-Fi view scans. Tab and Shift+Tab, or 1 to 6, turn the view; Esc closes.
FocusScope {
    id: root

    // Done here (a choice made, an action that leaves): whoever shows it closes it.
    signal done()
    focus: true

    readonly property real preferredWidth: 700
    readonly property real preferredHeight: 620

    readonly property var _views: [
        { "id": "devices",     "icon": "󰛳", "label": "Devices",     "count": NetworkSettings.devices.filter(d => d.state === "activated").length },
        { "id": "wifi",        "icon": "󰖩", "label": "Wi-Fi",       "count": 0 },
        { "id": "profiles",    "icon": "󰒓", "label": "Profiles",    "count": NetworkSettings.profiles.length },
        { "id": "hotspot",     "icon": "󰀃", "label": "Hotspot",     "count": 0 },
        { "id": "activity",    "icon": "󰋚", "label": "Activity",    "count": 0 },
        { "id": "permissions", "icon": "󰒃", "label": "Permissions", "count": 0 }
    ]

    readonly property string view: NetworkSettings.view

    function _turn(by: int): void {
        const i = root._views.findIndex(v => v.id === root.view)
        NetworkSettings.view = root._views[(i + by + root._views.length) % root._views.length].id
    }

    Keys.onPressed: event => {
        if (event.key === Qt.Key_Tab) root._turn(1)
        else if (event.key === Qt.Key_Backtab) root._turn(-1)
        else if (event.key >= Qt.Key_1 && event.key <= Qt.Key_6 && !(event.modifiers & Qt.ControlModifier))
            NetworkSettings.view = root._views[event.key - Qt.Key_1].id
        else if (event.key === Qt.Key_Escape) root.done()
        else return
        event.accepted = true
    }

    // ── Header: the views ─────────────────────────────────────────────────────
    // As glass has it (Theme.glass): ViewTabs, the views in its tray.
    ViewTabs {
        id: glassTabs
        anchors { top: parent.top; horizontalCenter: parent.horizontalCenter }
        visible: Theme.glass.enabled
        views: root._views
        current: root.view
        onChosen: id => NetworkSettings.view = id
    }

    Row {
        id: header
        anchors { top: parent.top; horizontalCenter: parent.horizontalCenter }
        visible: !Theme.glass.enabled
        height: 34
        spacing: 4

        Repeater {
            model: root._views
            delegate: Rectangle {
                id: tab
                required property var modelData
                required property int index
                readonly property bool _active: root.view === modelData.id

                height: header.height
                width: tabRow.implicitWidth + 22
                radius: height / 2
                color: _active ? Theme.widget.activeBackground
                     : tabHover.containsMouse ? Theme.widget.hoverBackground : "transparent"
                Behavior on color { ColorAnimation { duration: Theme.animation.duration } }

                Row {
                    id: tabRow
                    anchors.centerIn: parent
                    spacing: 6
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: tab.modelData.icon
                        color: tab._active ? Theme.colors.primary : Theme.widget.textColorDim
                        font.family: Theme.widget.fontFamily
                        font.pixelSize: Theme.widget.fontSize
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: Translation.tr(tab.modelData.label)
                        color: tab._active ? Theme.widget.textColor : Theme.widget.textColorDim
                        font.family: Theme.widget.fontFamily
                        font.pixelSize: Theme.widget.fontSizeSmall
                        font.bold: tab._active
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: tab.modelData.count > 0
                        text: tab.modelData.count
                        color: Theme.colors.primary
                        font.family: Theme.widget.fontFamily
                        font.pixelSize: Theme.widget.fontSizeSmall
                        font.bold: true
                    }
                }

                MouseArea {
                    id: tabHover
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: NetworkSettings.view = tab.modelData.id
                }
            }
        }
    }

    // ── The view ──────────────────────────────────────────────────────────────
    Loader {
        id: body
        anchors { top: Theme.glass.enabled ? glassTabs.bottom : header.bottom; topMargin: 14; left: parent.left; right: parent.right; bottom: footer.top; bottomMargin: 8 }
        visible: !NetworkSettings.importing
        focus: !NetworkSettings.importing
        sourceComponent: ({
            "devices": devices, "wifi": wifi, "profiles": profiles, "hotspot": hotspot,
            "activity": activity, "permissions": activity
        })[root.view] ?? devices
    }

    // ── A VPN's file to import: the picker, in place of the view ──────────────
    Loader {
        anchors { top: Theme.glass.enabled ? glassTabs.bottom : header.bottom; topMargin: 14; left: parent.left; right: parent.right; bottom: footer.top; bottomMargin: 8 }
        active: NetworkSettings.importing
        focus: active
        sourceComponent: FilePicker {
            title: Translation.tr("Import a VPN: a WireGuard .conf or an OpenVPN .ovpn")
            acceptLabel: "Import"
            multiple: false
            focus: true
            onAccepted: paths => {
                NetworkSettings.importing = false
                if (paths.length > 0)
                    NetworkSettings.importVpn(paths[0])
                NetworkSettings.view = "profiles"
            }
            onRejected: NetworkSettings.importing = false
        }
    }

    Component { id: devices; DevicesView {} }
    Component { id: wifi; WifiView {} }
    Component { id: profiles; ProfilesView {} }
    Component { id: hotspot; HotspotView {} }
    Component { id: activity; ActivityView { permissions: root.view === "permissions" } }

    // ── Footer: what the last command did ─────────────────────────────────────
    Text {
        id: footer
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
        height: 20
        elide: Text.ElideRight
        verticalAlignment: Text.AlignVCenter
        text: NetworkSettings.busy ? "󰔟  " + Translation.tr("Asking the manager…")
            : NetworkSettings.lastError !== "" ? "󰀨  " + NetworkSettings.lastError
            : NetworkSettings.lastDone !== "" ? "󰄬  " + NetworkSettings.lastDone
            : NetworkSettings.error !== "" ? "󰀨  " + NetworkSettings.error
            : Translation.tr("Tab turns the view · Esc closes")
        color: NetworkSettings.lastError !== "" || (NetworkSettings.error !== "" && !NetworkSettings.busy && NetworkSettings.lastDone === "")
            ? Theme.widget.colorCritical : Theme.widget.textColorDim
        font.family: Theme.widget.fontFamily
        font.pixelSize: Theme.widget.fontSizeSmall - 1
    }
}
