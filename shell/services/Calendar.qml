pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Yoke.Interface

// The person's calendars, from the unit calendar of the shell's application: its stream calendar.upcoming
// for what is on and what is next, and its question calendar.days for the days the clock page shows. The
// sources are the unit's arguments, which scripts/run.sh writes from ~/.config/yk-qshell/calendars.
//
// The days are asked again when the page shows other days, on every attachment, and when the stream's
// revision rises, which it does whenever a read changes what a source holds; never on a clock.
//
// ── Properties ────────────────────────────────────────────────────────────────
//   now, next      — the events on now and the next ones, as the stream carries them
//   from, count    — the days shown: the first, YYYY-MM-DD, and how many (at most 62)
//   days           — those days' events, by day: { "YYYY-MM-DD": [event, …] }
//   ready          — the days have been answered at least once
//   error          — why the calendar cannot be read, or ""
//
// An event is the unit's: id, source, title, location, start and end (ms since the epoch), all_day,
// recurring, and date for a whole day.
Singleton {
    id: root

    readonly property string unit: "calendar"

    property var now: []
    property var next: []
    property string from: ""
    property int count: 0
    property var days: ({})
    property bool ready: false
    property string error: ""

    property int _revision: -1
    property int _at: -1

    // Asks for `n` days from `first`, a Date, where they are not the ones held.
    function show(first: var, n: int): void {
        const day = Qt.formatDate(first, "yyyy-MM-dd");
        if (day === from && n === count)
            return;
        from = day;
        count = Math.min(n, 62);
        _ask();
    }

    function eventsOn(date: var): var {
        return days[Qt.formatDate(date, "yyyy-MM-dd")] || [];
    }

    function initialize(): void {}

    function _ask(): void {
        if (!Yoke.attached || from === "" || count === 0)
            return;
        const asked = from;
        Yoke.link.ask(unit, "calendar.days", JSON.stringify({ from: asked, days: count }), answer => {
            const a = Yoke.json(answer);
            if (!a || asked !== root.from)
                return;
            const byDay = {};
            for (const d of a.days || [])
                byDay[d.date] = d.events || [];
            root.days = byDay;
            root.ready = true;
            root.error = "";
        }, refusal => {
            root.error = "calendar refused calendar.days: " + refusal.code;
        });
    }

    function _start(): void {
        if (!Yoke.attached || !delivery.open)
            return;
        _at = -1;
        Yoke.link.startStream(unit, "calendar.upcoming", null, refusal => {
            root.error = "calendar did not start calendar.upcoming: " + refusal.code;
        });
    }

    Connections {
        target: Yoke
        function onAttachedChanged(): void {
            root._start();
            root._ask();
        }
        // The delivery opened on the incarnation before is left open but silent: it is opened again, and
        // starts the stream once open.
        function onUnitRestarted(unit: string): void {
            if (unit !== root.unit)
                return;
            delivery.active = false;
            delivery.active = true;
            root._ask();
        }
    }

    // The stream states its present when it starts, and again at every change.
    Delivery {
        id: delivery

        attachment: Yoke.link
        unit: root.unit
        stream: "calendar.upcoming"
        onOpenChanged: root._start()
        onEnded: reopen.restart()
        onFrame: frame => {
            const v = Yoke.json(frame.payload);
            if (!v || (v.sequence !== undefined && v.sequence <= root._at))
                return;
            if (v.sequence !== undefined)
                root._at = v.sequence;
            root.now = v.now || [];
            root.next = v.next || [];
            if (v.revision !== undefined && v.revision !== root._revision) {
                const first = root._revision === -1;
                root._revision = v.revision;
                if (!first)
                    root._ask();
            }
        }
    }

    // A delivery that ended is opened again, every second while the attachment holds.
    Timer {
        id: reopen
        interval: 1000
        onTriggered: {
            if (!Yoke.attached || delivery.open)
                return;
            delivery.active = false;
            delivery.active = true;
        }
    }
}
