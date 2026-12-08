pragma ComponentBehavior: Bound

import QtQuick

import qs.themes

// SignalBars — the strength of a device's signal as four bars rising, as Blueman shows it: the bars lit
// are those `bars` says (0–4, from BluetoothGlyphs.bars); nothing where no signal is heard (-1).
Row {
    id: root

    property int bars: -1

    visible: root.bars >= 0
    spacing: 2
    height: 12

    Repeater {
        model: 4
        delegate: Rectangle {
            required property int index
            y: root.height - height
            width: 3
            height: 3 + index * 3
            radius: 1
            color: index < root.bars ? Theme.widget.textColor : Theme.widget.activeBackground
        }
    }
}
