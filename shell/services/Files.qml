pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell

// The host's files, from the unit files of the shell's application (com.yoke.files): the places a person
// starts from, a directory's entries a page at a time, a search by name, and the files used lately. Read
// only, and only within the roots the application names: a path outside is refused by the Plugin.
//
// While `watching`, the stream files.changes flows: the Plugin watches the last directories listed, and
// `changed(path)` says when one of them changed, so that whoever shows it lists it again.
//
// ── Properties ────────────────────────────────────────────────────────────────
//   available  — the Plugin answered its places
//   places     — [{id, name, path}]: home, desktop, documents, downloads, music, pictures, videos,
//                bookmark, root
//   roots      — the directories the Plugin reads under
//   watching   — set by whoever shows a directory: the changes flow while it is true
//
// ── API ───────────────────────────────────────────────────────────────────────
//   list(path, options, done, failed)     — options as files.list takes them: {offset, limit, hidden,
//                                           sort, descending, dirs_first}; done({path, parent, total,
//                                           offset, entries})
//   search(root, pattern, done, failed)   — done({entries, truncated})
//   recent(done, failed)                  — done({entries})
//   An entry: {name, path, kind, link, outside, size, modified, media_type, hidden}
Singleton {
    id: root

    readonly property string unit: "files"

    property var places: []
    property var roots: []
    readonly property bool available: places.length > 0
    property bool watching: false

    signal changed(string path)

    function list(path: string, options: var, done: var, failed: var): void {
        const payload = Object.assign({ "path": path }, options ?? {});
        _ask("files.list", payload, done, failed);
    }
    function search(under: string, pattern: string, done: var, failed: var): void {
        _ask("files.search", { "root": under, "pattern": pattern, "limit": 200 }, done, failed);
    }
    function recent(done: var, failed: var): void {
        _ask("files.recent", { "limit": 30 }, done, failed);
    }

    function _ask(type: string, payload: var, done: var, failed: var): void {
        Yoke.link.ask(unit, type, JSON.stringify(payload), answer => {
            const v = Yoke.json(answer);
            if (v && done)
                done(v);
        }, refusal => {
            if (failed)
                failed(refusal.message || refusal.code);
        });
    }

    function _placed(v: var): void {
        root.places = v.places ?? [];
        root.roots = v.roots ?? [];
    }

    // The places, at every attachment and whenever the unit comes back.
    function _askPlaces(): void {
        _ask("files.places", {}, v => root._placed(v), () => {});
    }
    Connections {
        target: Yoke
        function onAttachedChanged(): void { if (Yoke.attached) root._askPlaces() }
        function onUnitRestarted(unit: string): void { if (unit === root.unit) root._askPlaces() }
    }
    Component.onCompleted: if (Yoke.attached) root._askPlaces()

    // The changes have no present to state: the places stand for it, and each frame names a directory.
    StreamJoin {
        unit: root.unit
        stream: "files.changes"
        question: "files.places"
        wanted: root.watching
        onValue: v => {
            if (v.places !== undefined)
                root._placed(v);
            else if (v.path)
                root.changed(v.path);
        }
    }
}
