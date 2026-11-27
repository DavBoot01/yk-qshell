pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io

// What the host is, from the unit system-info of the shell's application: its question system.info, asked
// on every attachment, whose os_release is what the operating system says of itself. Nothing here reads
// /etc/os-release.
//
// The desktop and the windowing system belong to the person's session, not to the host, so they stay the
// shell's own, read from its environment.
//
// ── Properties ────────────────────────────────────────────────────────────────
//   distroName         — the pretty name, or the name, or "Unknown"
//   distroId           — the operating system's identifier, or "unknown"
//   logo               — its logo's icon name, or distroIcon
//   homeUrl … privacyPolicyUrl — its addresses, empty where it states none
//   hostname, kernelVersion    — as system-info answers them
//   desktopEnvironment, windowingSystem — the session's
Singleton {
    id: root

    readonly property string unit: "system-info"

    property string distroName: "Unknown"
    property string distroId: "unknown"
    property string distroIcon: "linux-symbolic"
    property string logo: "linux-symbolic"
    property string homeUrl: ""
    property string documentationUrl: ""
    property string supportUrl: ""
    property string bugReportUrl: ""
    property string privacyPolicyUrl: ""
    property string hostname: ""
    property string kernelVersion: ""
    property string desktopEnvironment: ""
    property string windowingSystem: ""

    // Lifecycle
    property bool loading: false
    property bool ready: false
    property string error: ""

    property bool _hostReady: false
    property bool _envReady: false

    // Idempotent: no-op if already loading or ready
    function initialize(): void {
        if (loading || ready)
            return;
        loading = true;
        error = "";
        _envProc.running = true;
        _ask();
    }

    Component.onCompleted: initialize()

    function _checkReady(): void {
        if (_hostReady && _envReady) {
            loading = false;
            ready = true;
        }
    }

    // The host, from system-info, once attached; asked again on every attachment.
    function _ask(): void {
        if (!Yoke.attached)
            return;
        Yoke.link.ask(unit, "system.info", "", answer => {
            const info = Yoke.json(answer);
            if (!info) {
                error = "system-info answered no snapshot";
                return;
            }
            const os = info.os_release || {};
            root.distroName = os.pretty_name || (os.name || info.os_name || "").replace(/Linux/i, "").trim() || "Unknown";
            root.distroId = os.id || "unknown";
            root.homeUrl = os.home_url || "";
            root.documentationUrl = os.documentation_url || "";
            root.supportUrl = os.support_url || "";
            root.bugReportUrl = os.bug_report_url || "";
            root.privacyPolicyUrl = os.privacy_policy_url || "";
            root.logo = os.logo || root.distroIcon;
            root.hostname = info.hostname || "";
            root.kernelVersion = info.kernel_version || "";
            root.error = "";
            root._hostReady = true;
            root._checkReady();
        }, refusal => {
            console.warn("system-info: system.info refused: " + refusal.code);
            root.error = "system-info refused system.info: " + refusal.code;
        });
    }

    Connections {
        target: Yoke

        function onAttachedChanged(): void {
            root._ask();
        }
    }

    // The session: XDG_CURRENT_DESKTOP, WAYLAND_DISPLAY
    Process {
        id: _envProc
        command: ["bash", "-c", "echo $XDG_CURRENT_DESKTOP,$WAYLAND_DISPLAY"]
        stdout: StdioCollector {
            id: _envCollector
            onStreamFinished: {
                const [desktop, wayland] = _envCollector.text.split(",");
                root.desktopEnvironment = desktop.trim();
                root.windowingSystem = wayland.trim().length > 0 ? "Wayland" : "X11";
                root._envReady = true;
                root._checkReady();
            }
        }
    }
}
