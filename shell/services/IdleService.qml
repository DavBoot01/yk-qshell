pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

// What happens while nobody touches the computer, as the compositor tells idleness (ext-idle-notify):
//
//   dim        the screen's light lowered to a third (Brightness), and given back at the first touch
//   lock       the session locked (LockService)
//   screen off the monitors put to sleep (DisplayService), woken at the first touch; while locked, sooner
//   suspend    the host suspended (SessionService), on battery only unless asked on mains too
//
// Each after its own time, 0 for never; kept in ~/.local/state/yk-qshell/idle.json. Nothing happens while
// an application inhibits idleness (a video playing, a call), while the host is kept awake from the
// shell, or when it is turned off here.
//
// ── Properties ────────────────────────────────────────────────────────────────
//   enabled, dim, lock, screenOff, suspend (seconds), suspendOnMains, lockedScreenOff (seconds)
//   idle     — nobody touched the computer for `dim` seconds, or the first time that is set
//   holds    — something holds idleness back: the host kept awake, or idleness off
Singleton {
    id: root

    property alias enabled: kept.enabled
    property alias dim: kept.dim
    property alias lock: kept.lock
    property alias screenOff: kept.screenOff
    property alias suspend: kept.suspend
    property alias suspendOnMains: kept.suspendOnMains
    property alias lockedScreenOff: kept.lockedScreenOff

    readonly property bool holds: !root.enabled || SessionService.keepAwake
    readonly property bool idle: dimMonitor.isIdle

    function initialize(): void {}

    function set(name: string, value: var): void { kept[name] = value }

    // ── Dim ───────────────────────────────────────────────────────────────────
    // The light before dimming; -1 while not dimmed.
    property int _undimmed: -1

    IdleMonitor {
        id: dimMonitor
        enabled: !root.holds && root.dim > 0 && Brightness.available && !LockService.locked
        timeout: Math.max(5, root.dim)
        respectInhibitors: true
        onIsIdleChanged: {
            if (isIdle) {
                root._undimmed = Brightness.percent
                Brightness.set(Math.max(1, Math.round(Brightness.percent / 3)))
            } else if (root._undimmed >= 0) {
                Brightness.set(root._undimmed)
                root._undimmed = -1
            }
        }
    }

    // ── Lock ──────────────────────────────────────────────────────────────────
    IdleMonitor {
        enabled: !root.holds && root.lock > 0 && !LockService.locked
        timeout: Math.max(10, root.lock)
        respectInhibitors: true
        onIsIdleChanged: if (isIdle) LockService.lock()
    }

    // ── Screen off ────────────────────────────────────────────────────────────
    property bool _off: false

    function _sleep(): void {
        root._off = true
        DisplayService.power(false, "")
    }
    function _wake(): void {
        if (!root._off)
            return
        root._off = false
        DisplayService.power(true, "")
    }

    IdleMonitor {
        enabled: !root.holds && root.screenOff > 0
        timeout: Math.max(10, root.screenOff)
        respectInhibitors: true
        onIsIdleChanged: isIdle ? root._sleep() : root._wake()
    }
    // Locked, the screens go dark sooner: nobody reads a lock screen for long.
    IdleMonitor {
        enabled: LockService.locked && root.lockedScreenOff > 0
        timeout: Math.max(5, root.lockedScreenOff)
        respectInhibitors: false
        onIsIdleChanged: isIdle ? root._sleep() : root._wake()
    }

    // ── Suspend ───────────────────────────────────────────────────────────────
    IdleMonitor {
        enabled: !root.holds && root.suspend > 0 && (Battery.onBattery || root.suspendOnMains)
        timeout: Math.max(60, root.suspend)
        respectInhibitors: true
        onIsIdleChanged: if (isIdle && SessionService.may("suspend")) SessionService.suspend()
    }

    readonly property string _stateDir: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/yk-qshell"

    FileView {
        id: store
        path: root._stateDir + "/idle.json"
        watchChanges: true
        onFileChanged: reload()
        onAdapterUpdated: writeAdapter()
        printErrors: false
        JsonAdapter {
            id: kept
            property bool enabled: true
            property int dim: 150
            property int lock: 300
            property int screenOff: 330
            property int suspend: 900
            property bool suspendOnMains: false
            property int lockedScreenOff: 30
        }
    }
}
