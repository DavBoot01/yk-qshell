pragma ComponentBehavior: Bound

import QtQuick

import qs.themes

// OptionNote — a dim line of the desktop's options (DesktopOptions, MonitorOptions): a section's title, or
// what it says of itself; as wide as its column, elided.
Text {
    width: parent ? parent.width : 0
    color: Theme.widget.textColorDim
    font.family:    Theme.widget.fontFamily
    font.pixelSize: Theme.widget.fontSizeSmall
    elide: Text.ElideRight
}
