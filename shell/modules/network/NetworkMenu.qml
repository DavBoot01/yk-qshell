pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick

import qs.containers
import qs.services

// NetworkMenu — the network manager, in CenterOverlay ("center-overlay", contentId "network"): opened from
// the Wi-Fi page of the right panel, or with `qs ipc call network manager`.
CenterMenu {
    id: root

    // The service flows while the manager is shown.
    Binding {
        target: NetworkSettings
        property: "managerOpen"
        value: true
        when: root.opened
        restoreMode: Binding.RestoreBindingOrValue
    }

    contentId: "network"

    section: "network"

    sectionTitle: "Network"

    sectionGlyph: "󰛳"

    sectionGroup: "connections"

    sectionAbout: "The links of this host, the Wi-Fi around it, the saved profiles and the hotspot."
    content: Component { NetworkPanel {} }

    // A secured network to join, asked from the Wi-Fi page: the Wi-Fi view opens on its passphrase.
    property string askFor: ""

    // The view is NetworkSettings', which keeps it while the manager is shut.
    onOpening: view => {
        if (view)
            NetworkSettings.view = view
    }

    // Opens the Wi-Fi view on the passphrase of `ssid`.
    function join(ssid: string, screen): void {
        root.askFor = ssid
        root.open(screen, "wifi")
    }
}
