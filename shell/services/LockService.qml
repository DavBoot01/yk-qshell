pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Services.Pam

// The lock the shell draws (main_containers/SessionLock, with modules/lock/LockView), and the password that lets go of it, checked by PAM.
//
// The shell is the session's locker: the Plugin session runs with --client-locker, so a lock asked from
// anywhere — `loginctl lock-session`, the session menu, the host going to sleep, IdleService — reaches the
// shell as SessionService.lockWanted, and the shell locks. Once its lock is up it tells the Plugin, which
// sets logind's locked hint and lets a waiting sleep go on; once a person unlocked it, it tells the Plugin
// again. logind's Unlock (`loginctl unlock-session`) lets go of it too. A shell that restarts while the
// session is locked locks again at once. Where the Plugin locks with a program of its own, or does not
// answer, `lock()` locks here all the same.
//
// ── Properties ────────────────────────────────────────────────────────────────
//   locked      — the lock is wanted: the lock screen is shown
//   secure      — the compositor says every output is covered
//   since       — when the lock began (ms)
//   password    — what is typed, shared by every screen's field
//   checking    — PAM is checking the password
//   message     — what PAM said last, or why the password was refused
//   failed      — the last password was refused
//   failures    — how many in a row
//
// ── Functions ─────────────────────────────────────────────────────────────────
//   lock()      — lock now, through logind where the Plugin listens for it
//   submit()    — check the password typed
Singleton {
    id: root

    property bool locked: false
    property bool secure: false
    property real since: 0
    property string password: ""
    readonly property bool checking: pam.active
    property string message: ""
    property bool failed: false
    property int failures: 0

    function initialize(): void {}

    function lock(): void {
        root._lockHere()
        if (SessionService.ready && SessionService.clientLocker)
            SessionService.lock()
    }

    function submit(): void {
        if (root.password === "" || pam.active)
            return
        root.failed = false
        root.message = ""
        pam.start()
    }

    function _lockHere(): void {
        if (root.locked)
            return
        root.password = ""
        root.failed = false
        root.message = ""
        root.since = Date.now()
        root.locked = true
    }

    function _unlocked(): void {
        root.locked = false
        root.secure = false
        root.password = ""
        root.failures = 0
        if (SessionService.clientLocker)
            SessionService.setLockerLocked(false)
    }

    // The lock screen says when every output is covered: then the Plugin is told.
    onSecureChanged: if (root.secure && root.locked && SessionService.clientLocker) SessionService.setLockerLocked(true)

    Connections {
        target: SessionService
        function onLockWantedChanged(): void {
            if (SessionService.lockWanted)
                root._lockHere()
            else if (root.locked && SessionService.clientLocker && !pam.active)
                root._unlocked()     // logind's Unlock
        }
    }

    PamContext {
        id: pam
        // A reply PAM asks for is the password typed; it is not kept once given.
        onResponseRequiredChanged: {
            if (!responseRequired)
                return
            respond(root.password)
        }
        onMessageChanged: {
            if (message !== "" && !responseRequired)
                root.message = message
        }
        onCompleted: result => {
            if (result === PamResult.Success) {
                root._unlocked()
                return
            }
            root.password = ""
            root.failed = true
            root.failures += 1
            root.message = result === PamResult.MaxTries ? Translation.tr("Too many tries: wait a moment")
                : Translation.tr("Wrong password")
        }
        onError: error => {
            root.password = ""
            root.failed = true
            root.message = Translation.tr("The password cannot be checked") + " (" + error + ")"
        }
    }
}
