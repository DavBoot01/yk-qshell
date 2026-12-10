import QtQuick

import qs.themes

// DimText — a small, dim line beside a figure: a unit, a time, a detail.
Text {
    color: Theme.widget.textColorDim
    font.family: Theme.widget.fontFamily
    font.pixelSize: Theme.widget.fontSizeSmall - 1
}
