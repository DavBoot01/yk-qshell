pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick

import qs.containers
import qs.services

// BluetoothManager — the Bluetooth manager, in CenterOverlay ("center-overlay", contentId "bluetooth"):
// opened from the Bluetooth page of the right panel, or with `qs ipc call bluetooth toggle`. Files to send
// are chosen in it, with the shell's own file picker on the Plugin files.
CenterMenu {
    id: root

    // The service flows while the manager is shown.
    Binding {
        target: BluetoothService
        property: "managerShown"
        value: true
        when: root.opened
        restoreMode: Binding.RestoreBindingOrValue
    }

    contentId: "bluetooth"

    section: "bluetooth"

    sectionTitle: "Bluetooth"

    sectionGlyph: "󰂯"

    sectionGroup: "connections"

    sectionAbout: "The adapter, the devices paired and those in range, and the files they send."
    content: Component { ManagerPanel {} }

    // The view shown: "devices" | "nearby" | "files" | "adapter"; kept between openings.
    view: "devices"

    // Devices with no name of their own are left out of those in range, as Blueman leaves them by default.
    property bool showUnnamed: false

    // The device files are being chosen for, in the manager's own file picker; "" while none is.
    property string sendTo: ""
    onOpenedChanged: if (!root.opened) root.sendTo = ""

    // Opens the manager on the file picker for that device.
    function chooseFor(address: string, screen): void {
        root.sendTo = address
        if (!root.opened)
            root.open(screen, "devices")
    }
}
