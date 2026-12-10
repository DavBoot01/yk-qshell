pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell

import qs.themes
import qs.services
import qs.main_containers

// BarOverflow — the gadgets a zone of the bar has no room for, or put there (mode `menu`), in a speech
// bubble whose tip points at the zone's "…" chip. Each is the gadget itself, with its name: a click on it
// does what it does in the bar — opens its panel, its own bubble —, which closes this one.
//
//   BarOverflow.toggle(chip, zone)      the zone: a BarZone, whose `behind` the bubble follows while open
Singleton {
    id: root

    readonly property bool opened: bubble.opened
    property var _zone: null

    function toggle(anchor: Item, zone: var): void {
        if (bubble.opened && root._zone === zone) {
            bubble.close()
            return
        }
        root._zone = zone
        bubble.open(anchor)
    }
    function close(): void { bubble.close() }

    // The bar's zones, every monitor's: `qs ipc call bar more <zone>` opens the focused monitor's.
    property var zones: []
    function register(z: Item): void { root.zones = root.zones.concat([z]) }
    function unregister(z: Item): void { root.zones = root.zones.filter(x => x !== z) }
    function openOn(screenName: string, zoneName: string): string {
        if (bubble.opened) {
            bubble.close()
            return "closed"
        }
        const z = root.zones.find(x => x.zone === zoneName && x.screenName === screenName)
        if (!z)
            return "no such zone"
        if (z.behind.length === 0)
            return "nothing behind the \"…\""
        root.toggle(z.moreChip, z)
        return "opened: " + z.behind.map(e => e.id).join(", ")
    }

    BubblePanel {
        id: bubble
        panelId: "bar-overflow"
        bodyWidth: 300

        Column {
            width: parent.width
            spacing: 4

            Repeater {
                model: root._zone ? root._zone.behind : []
                delegate: Item {
                    id: row
                    required property var modelData
                    readonly property var g: root._zone.catalog[modelData.id]
                    width: parent.width
                    height: 34

                    Loader {
                        id: chip
                        anchors { left: parent.left; verticalCenter: parent.verticalCenter }
                        sourceComponent: row.g.chip
                    }
                    Text {
                        anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
                        text: Translation.tr(row.modelData.name)
                        color: Theme.widget.textColorDim
                        font.family: Theme.widget.fontFamily
                        font.pixelSize: Theme.widget.fontSizeSmall
                    }
                }
            }

            Text {
                width: parent.width
                topPadding: 4
                horizontalAlignment: Text.AlignHCenter
                text: "󰒓  " + Translation.tr("Arrange the bar")
                color: Theme.colors.primary
                font.family: Theme.widget.fontFamily
                font.pixelSize: Theme.widget.fontSizeSmall
                TapHandler {
                    cursorShape: Qt.PointingHandCursor
                    onTapped: BarSettings.open()
                }
            }
        }
    }
}
