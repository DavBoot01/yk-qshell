pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell

import qs.themes
import qs.services
import qs.containers

// DesktopOptions — the options of one virtual desktop, in a speech bubble
// (BubblePanel) whose tip points at the desktop's square in the bar.
//
//   DesktopOptions.open(anchor, desktop)   // anchor: the square; desktop: 1-based
//
// From the bar's indicator:
//   onOptionsRequested: (desktop, anchor) => DesktopOptions.open(anchor, desktop)
//
// It shows the desktop's number and name, renames it (Enter applies, Escape
// gives the old name back; it stays open), moves the focused window to it
// (alone or following it; either closes the bubble), adds a desktop at the end
// or removes this one (where the number of desktops can change and hyprland-vdm
// does not manage it with spare desktops; either closes the bubble), and picks
// the monitor profile (automatic, or one that applies to the monitors; closes
// the bubble), shows every monitor's slot and desktop (DesktopOverlay.identify), or opens the overview of
// the desktops and their windows (Overview.open); either closes the bubble.
// It arranges the monitors by hand (hyprland-vdm 0.8): *Arrange monitors* stops
// hyprland-vdm's profiles and opens wdisplays; then *Copy profile* puts the
// profile for the monitors as they are on the clipboard, to paste into
// hyprland.lua, and *Cancel* puts the monitors back. The bubble stays open.
// After a restart it says how many reopened windows still wait to go back to
// their place, and can forget them (closes the bubble).
// It picks the desktop's layout until the next reload (hyprland-vdm 0.9), and
// puts back what the configuration says; the bubble stays open.
// Everything else goes through VirtualDesktops.
//
// A singleton, so the bar reaches it without wiring through shell.qml; its
// window is made at the first reference and stays hidden until open().
BubbleMenu {
    id: root

    contentId: "desktop-options"
    bodyWidth: 300

    // ── API ───────────────────────────────────────────────────────────────────
    readonly property bool opened: root.shown
    readonly property int  desktop: root._desktop

    // The bubble's content takes the name to edit as it opens, and again for another desktop's square.
    function open(anchor: Item, desktop: int): void {
        root._desktop = desktop
        root.show(anchor)
        root.asked()
    }
    signal asked()

    function close(): void {
        root.hide()
    }

    // ── State ─────────────────────────────────────────────────────────────────
    property int _desktop: 0
    readonly property var _entry: VirtualDesktops.desktops.find(d => d.index === root._desktop) ?? null
    readonly property string _name: root._entry?.name ?? ""
    readonly property bool _usable: VirtualDesktops.available && root._entry !== null

    // ── A button of the bubble ────────────────────────────────────────────────
    component Action: Rectangle {
        id: action
        property string text: ""
        property bool   selected: false
        signal clicked()

        implicitWidth:  label.implicitWidth + 20
        implicitHeight: 28
        radius: Theme.rounding.button
        opacity: action.enabled ? 1 : 0.45
        color: action.selected ? Theme.widget.activeBackground
             : hover.containsMouse && action.enabled ? Theme.widget.hoverBackground
             : Theme.widget.subtleBackground
        Behavior on color { ColorAnimation { duration: 120 } }

        Text {
            id: label
            anchors { fill: parent; leftMargin: 10; rightMargin: 10 }
            verticalAlignment:   Text.AlignVCenter
            horizontalAlignment: Text.AlignHCenter
            text:  action.text
            elide: Text.ElideRight
            color: Theme.widget.textColor
            font.family:    Theme.widget.fontFamily
            font.pixelSize: Theme.widget.fontSizeSmall
        }

        MouseArea {
            id: hover
            anchors.fill: parent
            hoverEnabled: true
            enabled:      action.enabled
            cursorShape:  Qt.PointingHandCursor
            onClicked:    action.clicked()
        }
    }

    component Caption: Text {
        width: parent ? parent.width : 0
        color: Theme.widget.textColorDim
        font.family:    Theme.widget.fontFamily
        font.pixelSize: Theme.widget.fontSizeSmall
        elide: Text.ElideRight
    }

    // ── The bubble ────────────────────────────────────────────────────────────
    content: Component {
        Column {
            id: options
            width: parent.width

            // The name, ready to be typed over: as it opens, for another desktop, and when it changes
            // elsewhere (unless it is being edited).
            function _ask(): void {
                nameField.reset()
                nameField.forceActiveFocus()
                nameField.selectAll()
            }
            Component.onCompleted: _ask()
            Connections {
                target: root
                function onAsked(): void { options._ask() }
                function on_NameChanged(): void { if (!nameField.edited) nameField.reset() }
            }
            spacing: 12

            // ── Header: the number and the name ───────────────────────────────
            Row {
                width: parent.width
                spacing: 10

                Rectangle {
                    width: 34; height: 34
                    radius: Theme.rounding.button
                    color: root._entry?.active ? Theme.colors.primary : Theme.widget.activeBackground
                    Text {
                        anchors.centerIn: parent
                        text: root._desktop
                        color: root._entry?.active ? Theme.colors.background : Theme.widget.textColor
                        font.family:    Theme.widget.fontFamily
                        font.pixelSize: Theme.widget.fontSizeLarge
                        font.bold:      true
                    }
                }

                Column {
                    width: parent.width - 44
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 2

                    Text {
                        width: parent.width
                        text: root._name !== "" ? root._name : Translation.tr("Desktop") + " " + root._desktop
                        color: Theme.widget.textColor
                        font.family:    Theme.widget.fontFamily
                        font.pixelSize: Theme.widget.fontSize
                        font.bold:      true
                        elide: Text.ElideRight
                    }
                    Caption {
                        text: {
                            const e = root._entry
                            if (!VirtualDesktops.available)
                                return VirtualDesktops.loading ? Translation.tr("Waiting for the desktops…")
                                     : VirtualDesktops.reason !== "" ? VirtualDesktops.reason
                                     : Translation.tr("Virtual desktops unavailable")
                            if (!e)
                                return Translation.tr("No such desktop")
                            const w = e.windows === 0 ? Translation.tr("no windows")
                                    : e.windows + " " + Translation.tr(e.windows === 1 ? "window" : "windows")
                            return e.active ? Translation.tr("Active") + " · " + w : w
                        }
                    }
                }
            }

            // ── Name ──────────────────────────────────────────────────────────
            Column {
                width: parent.width
                spacing: 4

                Caption { text: Translation.tr("Name") }

                Rectangle {
                    width: parent.width; height: 30
                    radius: Theme.rounding.button
                    color: Theme.widget.subtleBackground
                    border.width: 1
                    border.color: nameField.activeFocus ? Theme.colors.primary : "transparent"

                    TextInput {
                        id: nameField
                        anchors { fill: parent; leftMargin: 8; rightMargin: 8 }
                        verticalAlignment: TextInput.AlignVCenter
                        enabled: root._usable
                        clip: true
                        color: Theme.widget.textColor
                        selectionColor: Theme.widget.activeBackground
                        selectedTextColor: Theme.widget.textColor
                        font.family:    Theme.widget.fontFamily
                        font.pixelSize: Theme.widget.fontSize
                        maximumLength: 64

                        readonly property bool edited: nameField.text !== root._name

                        function reset(): void {
                            nameField.text = root._name
                        }

                        onAccepted: {
                            const name = nameField.text.trim()
                            if (name !== "" && name !== root._name)
                                VirtualDesktops.rename(root._desktop, name)
                            else
                                nameField.reset()
                        }
                        // Escape gives the old name back; with nothing to undo,
                        // it goes on to the bubble, which closes.
                        Keys.onEscapePressed: event => {
                            if (nameField.edited) {
                                nameField.reset()
                                event.accepted = true
                            } else {
                                event.accepted = false
                            }
                        }

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            visible: nameField.text === ""
                            text: Translation.tr("Desktop") + " " + root._desktop
                            color: Theme.widget.textColorDim
                            font: nameField.font
                        }
                    }
                }

                Caption {
                    text: Translation.tr("Enter renames, Escape cancels")
                    visible: nameField.activeFocus && nameField.edited
                }
            }

            // ── The focused window ────────────────────────────────────────────
            Column {
                width: parent.width
                spacing: 4

                Caption { text: Translation.tr("Focused window") }

                Row {
                    width: parent.width
                    spacing: 6

                    Action {
                        width: (parent.width - parent.spacing) / 2
                        enabled: root._usable
                        text: Translation.tr("Move here")
                        onClicked: {
                            VirtualDesktops.moveWindowTo(root._desktop, false)
                            root.close()
                        }
                    }
                    Action {
                        width: (parent.width - parent.spacing) / 2
                        enabled: root._usable
                        text: Translation.tr("Move and follow")
                        onClicked: {
                            VirtualDesktops.moveWindowTo(root._desktop, true)
                            root.close()
                        }
                    }
                }
            }

            // ── Layout ────────────────────────────────────────────────────────
            // The desktop's layout, until Hyprland's configuration is reloaded.
            // None selected: the desktop has none of its own, Hyprland's applies.
            Column {
                id: layoutPick
                width: parent.width
                spacing: 4
                visible: root._usable && root._entry.properties !== undefined

                readonly property string layout: root._entry?.properties?.layout ?? ""
                readonly property var runtime: root._entry?.runtime ?? []

                Caption {
                    text: Translation.tr("Layout") + ": "
                        + (layoutPick.layout !== "" ? layoutPick.layout : Translation.tr("Hyprland's"))
                        + (layoutPick.runtime.length > 0 ? " · " + Translation.tr("until the next reload") : "")
                }

                Flow {
                    width: parent.width
                    spacing: 6

                    Repeater {
                        model: ["dwindle", "master", "scrolling", "monocle"]
                        delegate: Action {
                            required property string modelData
                            text: modelData
                            selected: layoutPick.layout === modelData
                            onClicked: VirtualDesktops.setProperties(root._desktop, { "layout": modelData })
                        }
                    }

                    Action {
                        visible: layoutPick.runtime.length > 0
                        text: Translation.tr("As configured")
                        onClicked: VirtualDesktops.resetProperties(root._desktop, [])
                    }
                }
            }

            // ── Adding and removing desktops ──────────────────────────────────
            // Shown where the number of desktops can change. Removing this
            // desktop sends its windows to the previous one and renumbers the
            // following ones, so the bubble closes: its number would be another
            // desktop's.
            Column {
                id: countSection
                width: parent.width
                spacing: 4
                visible: VirtualDesktops.available
                    && (VirtualDesktops.min < VirtualDesktops.max || VirtualDesktops.dynamic !== null)

                readonly property string hint: {
                    const v = VirtualDesktops
                    if (v.dynamic !== null)
                        return Translation.tr("Added and removed automatically")
                    if (v.count >= v.max)
                        return Translation.tr("At most") + " " + v.max + " " + Translation.tr("desktops")
                    if (v.count <= v.min)
                        return Translation.tr("At least") + " " + v.min + " " + Translation.tr("desktops")
                    return ""
                }

                Caption {
                    text: Translation.tr("Desktops") + ": " + VirtualDesktops.count
                        + (countSection.hint !== "" ? " · " + countSection.hint : "")
                }

                Row {
                    width: parent.width
                    spacing: 6

                    Action {
                        width: (parent.width - parent.spacing) / 2
                        enabled: VirtualDesktops.canCreate
                        text: Translation.tr("Add a desktop")
                        onClicked: {
                            VirtualDesktops.createDesktop("")
                            root.close()
                        }
                    }
                    Action {
                        width: (parent.width - parent.spacing) / 2
                        enabled: root._usable && VirtualDesktops.canDestroy
                        text: Translation.tr("Remove this one")
                        onClicked: {
                            VirtualDesktops.destroyDesktop(root._desktop)
                            root.close()
                        }
                    }
                }
            }

            // ── Monitor profile ───────────────────────────────────────────────
            Column {
                id: profileSection
                width: parent.width
                spacing: 4
                visible: VirtualDesktops.available

                readonly property var current: VirtualDesktops.profile
                readonly property bool forced: current?.forced ?? false

                Caption {
                    text: Translation.tr("Monitor profile") + ": "
                        + (!profileSection.current || !profileSection.current.name ? Translation.tr("none")
                           : profileSection.current.name + " ("
                             + Translation.tr(profileSection.forced ? "forced" : "automatic") + ")")
                }

                Flow {
                    width: parent.width
                    spacing: 6

                    Action {
                        text: Translation.tr("Overview")
                        onClicked: {
                            root.close()
                            Overview.open()
                        }
                    }

                    Action {
                        text: Translation.tr("Identify monitors")
                        onClicked: {
                            root.close()
                            DesktopOverlay.identify()
                        }
                    }

                    Action {
                        text: Translation.tr("Automatic")
                        selected: !profileSection.forced
                        onClicked: {
                            VirtualDesktops.setProfile("auto")
                            root.close()
                        }
                    }

                    // The profiles that do not apply to the monitors connected
                    // show, but cannot be chosen.
                    Repeater {
                        model: VirtualDesktops.profiles
                        delegate: Action {
                            required property var modelData
                            text: modelData.name
                            enabled: modelData.applicable
                            selected: profileSection.forced
                                && profileSection.current.name === modelData.name
                            onClicked: {
                                VirtualDesktops.setProfile(modelData.name)
                                root.close()
                            }
                        }
                    }
                }
            }

            // ── Arranging the monitors by hand ────────────────────────────────
            // hyprland-vdm applies no profile while the monitors are arranged
            // with another tool; the profile for them is copied, to be pasted
            // into hyprland.lua. Reloading the configuration ends the editing.
            Column {
                id: layoutSection
                width: parent.width
                spacing: 4
                visible: VirtualDesktops.available && VirtualDesktops.profile !== null

                property string result: ""
                property bool   failed: false

                Connections {
                    target: VirtualDesktops
                    function onEditingChanged(): void {
                        layoutSection.result = ""
                        if (VirtualDesktops.editing)
                            profileName.text = VirtualDesktops.profile?.name ?? ""
                    }
                }

                Caption {
                    text: VirtualDesktops.editing ? Translation.tr("Arranging the monitors by hand")
                                                  : Translation.tr("Monitor layout")
                    color: VirtualDesktops.editing ? Theme.colors.primary : Theme.widget.textColorDim
                }

                Action {
                    visible: !VirtualDesktops.editing
                    text: Translation.tr("Arrange monitors")
                    onClicked: {
                        VirtualDesktops.editLayout()
                        Quickshell.execDetached(["wdisplays"])
                    }
                }

                Rectangle {
                    visible: VirtualDesktops.editing
                    width: parent.width; height: 30
                    radius: Theme.rounding.button
                    color: Theme.widget.subtleBackground
                    border.width: 1
                    border.color: profileName.activeFocus ? Theme.colors.primary : "transparent"

                    TextInput {
                        id: profileName
                        anchors { fill: parent; leftMargin: 8; rightMargin: 8 }
                        verticalAlignment: TextInput.AlignVCenter
                        clip: true
                        color: Theme.widget.textColor
                        selectionColor: Theme.widget.activeBackground
                        selectedTextColor: Theme.widget.textColor
                        font.family:    Theme.widget.fontFamily
                        font.pixelSize: Theme.widget.fontSize
                        maximumLength: 64
                        onAccepted: layoutSection.copy()

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            visible: profileName.text === ""
                            text: Translation.tr("Profile name")
                            color: Theme.widget.textColorDim
                            font: profileName.font
                        }
                    }
                }

                Row {
                    visible: VirtualDesktops.editing
                    width: parent.width
                    spacing: 6

                    Action {
                        width: (parent.width - parent.spacing) / 2
                        enabled: profileName.text.trim() !== ""
                        text: Translation.tr("Copy profile")
                        onClicked: layoutSection.copy()
                    }
                    Action {
                        width: (parent.width - parent.spacing) / 2
                        text: Translation.tr("Cancel")
                        onClicked: VirtualDesktops.cancelLayout()
                    }
                }

                Caption {
                    visible: layoutSection.result !== ""
                    text: layoutSection.result
                    wrapMode: Text.Wrap
                    elide: Text.ElideNone
                    color: layoutSection.failed ? Theme.widget.colorCritical : Theme.widget.textColorDim
                }

                function copy(): void {
                    const name = profileName.text.trim()
                    if (name === "")
                        return
                    VirtualDesktops.capture(name, r => {
                        layoutSection.failed = r.error !== undefined
                        if (layoutSection.failed) {
                            layoutSection.result = r.error
                            return
                        }
                        Quickshell.clipboardText = r.text
                        const w = r.warnings.length
                        layoutSection.result = Translation.tr("Copied: paste it into hyprland.lua and reload")
                            + (w > 0 ? " · " + w + " " + Translation.tr(w === 1 ? "warning" : "warnings")
                                       + ": " + r.warnings[0] : "")
                    })
                }
            }

            // ── Session ───────────────────────────────────────────────────────
            // Windows of the last session that have not opened again yet: the
            // next window of the same application goes back to their place.
            Column {
                width: parent.width
                spacing: 4
                visible: VirtualDesktops.pending > 0

                Caption {
                    text: Translation.tr("Windows waiting for their place") + ": " + VirtualDesktops.pending
                }

                Action {
                    text: Translation.tr("Forget them")
                    onClicked: {
                        VirtualDesktops.forgetPlaces()
                        root.close()
                    }
                }
            }
        }
    }
}
