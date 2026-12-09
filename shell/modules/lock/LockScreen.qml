pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland

import qs.services

// LockScreen — the session's lock, drawn by the shell over every monitor (ext-session-lock): while
// LockService.locked, nothing else of the session is shown nor reachable. Each monitor has a LockSurface;
// the password typed on any of them is the same. The compositor saying every output is covered is told to
// LockService, which tells the Plugin session.
//
// Should the shell end while locked, the compositor keeps the session locked, and the shell started again
// locks at once (SessionService.lockWanted).
Scope {
    WlSessionLock {
        id: lock
        locked: LockService.locked
        onSecureChanged: LockService.secure = lock.secure

        LockSurface {}
    }
}
