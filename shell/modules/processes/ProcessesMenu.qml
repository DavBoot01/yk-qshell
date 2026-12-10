pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick

import qs.containers
import qs.services

// ProcessesMenu — the processes, in CenterOverlay ("center-overlay", contentId "processes"): opened from the
// system page, a toast of a process hogging the host, or `qs ipc call processes open`.
CenterMenu {
    id: root

    contentId: "processes"
    content: Component { ProcessesPanel {} }

    // The seconds the panel's graphs span: 60, 120 or 300.
    property int span: 120

    // Opens sorted by `view` where one is given ("cpu", "memory"), and searching `detail` where one is.
    onOpening: (view, detail) => {
        if (view)
            ProcessesService.sort = view
        ProcessesService.search = detail ?? ""
    }

    // A process's state, as /proc writes it, for a person.
    function state(s: string): string {
        return ({ "R": "running", "S": "sleeping", "D": "waiting on I/O", "Z": "zombie", "T": "stopped",
                  "t": "traced", "I": "idle", "X": "dead" })[s] ?? s
    }
}
