pragma Singleton
pragma ComponentBehavior: Bound

import Quickshell
import QtQuick

Singleton {
    id: root

    readonly property string _assetsRoot: Qt.resolvedUrl("../assets/")

    function pathDistroLogo(distroId: string): string {
        // The ID of os-release; a distribution with no logo here takes the generic one.
        switch (distroId) {
            case "artix":
            case "arch":        return _assetsRoot + "distros/arch.svg"
            case "endeavouros": return _assetsRoot + "distros/endeavouros.svg"
            case "manjaro":     return _assetsRoot + "distros/logo-manjaro.svg"
            case "fedora":      return _assetsRoot + "distros/fedora.svg"
            case "linuxmint":   return _assetsRoot + "distros/mint.svg"
            case "elementary":  return _assetsRoot + "distros/elementary.svg"
            case "ubuntu":
            case "zorin":
            case "pop":         return _assetsRoot + "distros/ubuntu.svg"
            case "debian":
            case "raspbian":
            case "kali":        return _assetsRoot + "distros/debian.svg"
            case "alpine":      return _assetsRoot + "distros/alpinelinux.svg"
            case "opensuse-tumbleweed":
            case "opensuse-leap": return _assetsRoot + "distros/opensuse.svg"
            default:            return _assetsRoot + "distros/linux.svg"
        }
    }
}