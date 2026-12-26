pragma ComponentBehavior: Bound

import QtQuick
import Quickshell

import qs.themes
import qs.services

// MonitorOptions — the monitors in the desktop's options (DesktopOptions): the monitor profile (automatic,
// or one that applies to the monitors), and arranging them by hand (hyprland-vdm 0.8): *Arrange monitors*
// stops hyprland-vdm's profiles and opens wdisplays, *Copy profile* puts the profile for the monitors as
// they are on the clipboard, *Cancel* puts them back. The laptop's lid (hyprland-vdm 0.6), where an output
// is declared with lid = true: closed or open by hand, or following the lid switch. A choice that closes
// the bubble emits done().
Column {
    id: root

    signal done()

    // ── Monitor profile ───────────────────────────────────────────────
    Column {
        id: profileSection
        width: parent.width
        spacing: 4
        visible: VirtualDesktops.available

        readonly property var current: VirtualDesktops.profile
        readonly property bool forced: current?.forced ?? false

        OptionNote {
            text: Translation.tr("Monitor profile") + ": "
                + (!profileSection.current || !profileSection.current.name ? Translation.tr("none")
                   : profileSection.current.name + " ("
                     + Translation.tr(profileSection.forced ? "forced" : "automatic") + ")")
        }

        Flow {
            width: parent.width
            spacing: 6

            OptionButton {
                text: Translation.tr("Overview")
                onClicked: {
                    root.done()
                    Overview.open()
                }
            }

            OptionButton {
                text: Translation.tr("Identify monitors")
                onClicked: {
                    root.done()
                    DesktopOverlay.identify()
                }
            }

            OptionButton {
                text: Translation.tr("Automatic")
                selected: !profileSection.forced
                onClicked: {
                    VirtualDesktops.setProfile("auto")
                    root.done()
                }
            }

            // The profiles that do not apply to the monitors connected
            // show, but cannot be chosen.
            Repeater {
                model: VirtualDesktops.profiles
                delegate: OptionButton {
                    required property var modelData
                    text: modelData.name
                    enabled: modelData.applicable
                    selected: profileSection.forced
                        && profileSection.current.name === modelData.name
                    onClicked: {
                        VirtualDesktops.setProfile(modelData.name)
                        root.done()
                    }
                }
            }
        }
    }

    // ── Laptop lid ────────────────────────────────────────────────────
    // What hyprland-vdm counts the lid as, for choosing the profile: the
    // lid switch, or closed or open by hand until set back to automatic.
    Column {
        id: lidSection
        width: parent.width
        spacing: 4
        visible: VirtualDesktops.lid !== null

        readonly property bool closed: VirtualDesktops.lid?.closed === true
        readonly property bool manual: VirtualDesktops.lid?.source === "manual"

        OptionNote {
            text: Translation.tr("Laptop lid") + ": "
                + Translation.tr(lidSection.closed ? "closed" : "open") + " ("
                + Translation.tr(lidSection.manual ? "forced" : "automatic") + ")"
            color: lidSection.manual ? Theme.colors.primary : Theme.widget.textColorDim
        }

        Flow {
            width: parent.width
            spacing: 6

            OptionButton {
                text: Translation.tr("Automatic")
                selected: !lidSection.manual
                onClicked: VirtualDesktops.setLid("auto")
            }

            OptionButton {
                text: Translation.tr("Lid closed")
                selected: lidSection.manual && lidSection.closed
                onClicked: VirtualDesktops.setLid("closed")
            }

            OptionButton {
                text: Translation.tr("Lid open")
                selected: lidSection.manual && !lidSection.closed
                onClicked: VirtualDesktops.setLid("open")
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

        OptionNote {
            text: VirtualDesktops.editing ? Translation.tr("Arranging the monitors by hand")
                                          : Translation.tr("Monitor layout")
            color: VirtualDesktops.editing ? Theme.colors.primary : Theme.widget.textColorDim
        }

        OptionButton {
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

            OptionButton {
                width: (parent.width - parent.spacing) / 2
                enabled: profileName.text.trim() !== ""
                text: Translation.tr("Copy profile")
                onClicked: layoutSection.copy()
            }
            OptionButton {
                width: (parent.width - parent.spacing) / 2
                text: Translation.tr("Cancel")
                onClicked: VirtualDesktops.cancelLayout()
            }
        }

        OptionNote {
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
}
