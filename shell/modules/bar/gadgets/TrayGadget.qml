pragma ComponentBehavior: Bound

import QtQuick

import qs.services
import qs.containers
import qs.modules.tray

// TrayGadget — the icons of the applications in the tray
BarChip {
    content: Component {
        TrayBar { model: TrayService.items }
    }
}
