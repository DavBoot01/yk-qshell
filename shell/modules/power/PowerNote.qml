import QtQuick

import qs.themes

// PowerNote — a line of the power's settings, under its rows.
Text {
    width: parent ? parent.width : 0
    wrapMode: Text.WordWrap
    color: Theme.widget.textColorDim
    font.family: Theme.glass.enabled ? Theme.glass.sans : Theme.widget.fontFamily
    font.pixelSize: Theme.widget.fontSizeSmall
}
