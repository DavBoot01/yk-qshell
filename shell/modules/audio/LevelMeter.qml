pragma ComponentBehavior: Bound

import QtQuick

import qs.themes

// LevelMeter — a thin bar of what a node plays or records now: its peak, read as a volume is (the cube
// root of the linear level), rising at once and falling back slowly, as a meter's needle does. Near full
// scale it warns, at full scale it is critical.
//
// Props: level (linear peak, 0–1; below 0 when unknown), muted
Item {
    id: root

    property real level: -1
    property bool muted: false

    implicitHeight: 4

    // What the bar shows: the peak at once when louder, else falling from the last.
    property real _shown: 0
    onLevelChanged: root._step()
    function _step(): void {
        root._shown = Math.max(Math.cbrt(Math.max(0, root.level)), root._shown * 0.8)
    }
    // Falling goes on between samples that say the same.
    Timer {
        interval: 50
        repeat:   true
        running:  root.visible && root._shown > 0.001
        onTriggered: root._step()
    }

    Rectangle {
        anchors.fill: parent
        radius: height / 2
        color: Theme.widget.subtleBackground
    }

    Rectangle {
        height: parent.height
        width:  Math.max(0, Math.min(1, root._shown)) * parent.width
        radius: height / 2
        opacity: root.muted ? 0.35 : 0.9
        color: root._shown >= 0.999 ? Theme.widget.colorCritical
             : root._shown > 0.9    ? Theme.widget.colorWarn
             : Theme.widget.colorOk

        Behavior on width { NumberAnimation { duration: 60 } }
    }
}
