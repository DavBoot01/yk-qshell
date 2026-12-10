pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Io

// ThemeIpc — the theme:
//   qs ipc call theme set catppuccin-latte
//   qs ipc call theme list
IpcHandler {
    target: "theme"
    function set(name: string): string {
        return Theme.select(name) ? "" : `no theme "${name}": ${Theme.names.join(", ")}`
    }
    function list(): string { return Theme.names.join("\n") }
}
