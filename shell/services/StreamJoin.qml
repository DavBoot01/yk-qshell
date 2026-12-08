pragma ComponentBehavior: Bound

import QtQuick
import Yoke.Interface

// One stream of a unit, joined to the present without a gap: it opens the delivery, starts the stream, and
// only then asks the question that states the present with its sequence; frames arriving meanwhile are
// held, and those at or below that sequence dropped. Every value it lets through, the present first, is
// handed to `value`, in the order the unit counted them. On every attachment, the first or one after the
// Core came back, it joins again; and when the unit's delivery ends — the unit restarted, or crashed — it
// opens the delivery again, every second until the unit takes it, and joins again. When the unit
// restarts, the Core stops its streams and leaves the delivery open but silent: it opens the delivery
// again then, and joins again.
//
// `wanted` is followed once it settles: a flip and back in one turn of the event loop — a panel handing
// over to another — changes nothing, and a stream stopped is started again only once the Core has said it
// stopped, so a stop and a start never cross on the way.
//
// A stream whose values carry no sequence is not joined: each frame is handed on as it comes. A stream
// with no question to state its present — a meter's, whose sample is stale by the next — sets `question`
// to "": nothing is asked, and every frame is handed on from the start.
//
//   StreamJoin { unit: "power"; stream: "power.status"; onValue: v => … }
Item {
    id: join

    required property string unit
    required property string stream
    // The question that states the present; by default the stream's own name; "" for none.
    property string question: stream
    property string payload: "{}"
    // While false the stream is stopped and nothing is asked: a stream the shell shows only in a panel
    // flows only while the panel is open.
    property bool wanted: true

    readonly property bool joined: _held === null
    property string error: ""

    signal value(var v)

    property var _held: []
    property var _at: undefined
    property bool _joining: false
    // The stream was started by this join and not stopped since; a stop is on its way.
    property bool _started: false
    property bool _stopping: false

    function _join(): void {
        if (_joining || _stopping || !wanted || !Yoke.attached || !delivery.open)
            return;
        _joining = true;
        _started = true;
        _held = [];
        _at = undefined;
        Yoke.link.startStream(unit, stream, null, refusal => {
            error = unit + " did not start " + stream + ": " + refusal.code;
        });
        if (question === "") {
            _held = null;
            return;
        }
        Yoke.link.ask(unit, question, payload, answer => {
            const present = Yoke.json(answer);
            if (!present)
                return;
            error = "";
            const held = _held;
            _held = null;
            _apply(present);
            for (const v of held)
                _apply(v);
        }, refusal => {
            error = unit + " refused " + question + ": " + refusal.code;
            _joining = false;
        });
    }

    function _apply(v: var): void {
        if (v.sequence !== undefined) {
            if (_at !== undefined && v.sequence <= _at)
                return;
            _at = v.sequence;
        }
        join.value(v);
    }

    onWantedChanged: Qt.callLater(join._settle)

    // Brings the stream to what is wanted, as it stands now.
    function _settle(): void {
        if (_stopping)
            return;
        if (wanted && !_started) {
            _joining = false;
            _join();
        } else if (!wanted && _started) {
            _joining = false;
            _started = false;
            _stopping = true;
            _held = [];
            const stopped = () => {
                join._stopping = false;
                join._settle();
            };
            Yoke.link.stopStream(unit, stream, stopped, stopped);
        }
    }

    Connections {
        target: Yoke
        function onAttachedChanged(): void {
            join._joining = false;
            join._started = false;
            join._stopping = false;
            join._join();
        }
        // The delivery opened on the incarnation before is not ended by the Core, and nothing more comes
        // through it: it is opened again, and joins again once open.
        function onUnitRestarted(unit: string): void {
            if (unit !== join.unit)
                return;
            join._joining = false;
            join._started = false;
            delivery.active = false;
            delivery.active = true;
        }
    }

    // A delivery that ended is not opened again by itself: it is, while the attachment holds.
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

    Delivery {
        id: delivery

        attachment: Yoke.link
        unit: join.unit
        stream: join.stream
        onOpenChanged: join._join()
        onEnded: {
            join._joining = false;
            reopen.restart();
        }
        onFrame: frame => {
            const v = Yoke.json(frame.payload);
            if (!v)
                return;
            if (join._held !== null)
                join._held.push(v);
            else
                join._apply(v);
        }
    }
}
