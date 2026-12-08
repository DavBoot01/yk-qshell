pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Yoke.Interface

// The shell's one attachment to its application: the channel `shell` of the instance YOKE_INSTANCE names.
// Every service that reads the system goes through it. When the Core ends the attachment — a restart, an
// update — the binding attaches again once the channel's socket is back, and each service learns the
// present again from `attached`. When one unit restarts alone — a crash, an update of its Plugin — the
// Core stops its streams and the attachment holds: `unitRestarted` says so, once the unit runs again, for
// the services reading it to start their streams again.
Singleton {
    id: root

    readonly property Attachment link: attachment
    readonly property bool attached: attachment.attached
    readonly property string instance: attachment.instance

    // A unit runs again as a new incarnation of itself; its streams were stopped.
    signal unitRestarted(string unit)

    // The incarnation of each unit last seen running.
    property var _incarnations: ({})

    // A payload read as JSON; null, said once on the console, when it is not.
    function json(bytes): var {
        const text = attachment.text(bytes);
        // An occurrence with no detail carries none: nothing to say of it.
        if (text === "")
            return null;
        try {
            return JSON.parse(text);
        } catch (e) {
            console.warn("yoke: a payload is not JSON: " + e);
            return null;
        }
    }

    // A unit is told restarted once it has had a moment to come up: its streams are started then.
    Timer {
        id: restarted

        property var units: []

        function later(unit: string): void {
            if (!units.includes(unit))
                units = units.concat([unit]);
            restart();
        }

        interval: 500
        onTriggered: {
            const units = restarted.units;
            restarted.units = [];
            for (const unit of units)
                root.unitRestarted(unit);
        }
    }

    Attachment {
        id: attachment

        instance: Quickshell.env("YOKE_INSTANCE") ?? ""
        channel: Quickshell.env("YK_QSHELL_CHANNEL") || "shell"
        attachAgain: true

        // Every unit's change of state reaches the attachment's standing subscription: one running as an
        // incarnation other than the one seen before has restarted.
        onReceived: event => {
            if (event.type !== "unit.condition.changed" && event.type !== "unit.state.changed")
                return;
            const unit = event.subject?.identity ?? "";
            const incarnation = event.subject?.incarnation ?? 0;
            if (event.subject?.kind !== "unit" || unit === "" || incarnation === 0)
                return;
            const seen = root._incarnations[unit];
            if (seen === incarnation)
                return;
            const incarnations = Object.assign({}, root._incarnations);
            incarnations[unit] = incarnation;
            root._incarnations = incarnations;
            if (seen !== undefined)
                restarted.later(unit);
        }

        onStatusChanged: {
            // A new attachment learns every unit's present anew: no restart is told for it.
            if (attached)
                root._incarnations = {};
            if (attached)
                console.info("yoke: attached to " + channel + " of " + instance + " (contract " + version + ")");
            else if (status === Attachment.Ended)
                console.warn("yoke: ended: " + failure.code + " " + failure.message);
        }
    }
}
