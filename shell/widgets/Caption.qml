import QtQuick

import qs.themes
import qs.services

// Caption — the dim, bold heading of a group in a manager's list: "Removable", "System", "Failed".
Text {
    property string label: ""

    text: Translation.tr(label)
    color: Theme.widget.textColorDim
    font.family: Theme.widget.fontFamily
    font.pixelSize: Theme.widget.fontSizeSmall
    font.bold: true
    topPadding: 6
    bottomPadding: 2
}
