pragma ComponentBehavior: Bound

import QtQuick

import qs.themes
import qs.services
import qs.modules.common

// OfferCard — the files a device offers, waiting for the person: for each, who offers it, its name and its
// size, and the answer. Hidden while no file waits. A file no one answers is refused by the Plugin after
// 60 s; one accepted lands in the receiving directory, under a name of its own where one is taken.
//
// Everything comes from BluetoothService.offers.
Rectangle {
    id: root

    readonly property var offers: BluetoothService.offers

    visible: offers.length > 0
    implicitHeight: visible ? column.implicitHeight + 16 : 0
    radius: Theme.rounding.button
    color: Qt.rgba(Theme.widget.colorWarn.r, Theme.widget.colorWarn.g, Theme.widget.colorWarn.b, 0.15)

    Column {
        id: column
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 8 }
        spacing: 8

        Repeater {
            model: root.offers
            delegate: Item {
                id: offer
                required property var modelData
                width: column.width
                height: Math.max(text.implicitHeight, buttons.height)

                Text {
                    id: glyph
                    anchors { left: parent.left; verticalCenter: parent.verticalCenter }
                    text: "󰁅"
                    color: Theme.widget.colorWarn
                    font.family:    Theme.widget.fontFamily
                    font.pixelSize: Theme.widget.fontSize
                }
                Text {
                    id: text
                    anchors { left: glyph.right; leftMargin: 8; right: buttons.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
                    wrapMode: Text.WordWrap
                    text: (offer.modelData.alias || offer.modelData.address) + " "
                        + Translation.tr("offers") + " <b>" + offer.modelData.name + "</b>"
                        + (offer.modelData.size !== null && offer.modelData.size !== undefined
                           ? " · " + BluetoothGlyphs.size(offer.modelData.size) : "")
                    textFormat: Text.StyledText
                    color: Theme.widget.textColor
                    font.family:    Theme.widget.fontFamily
                    font.pixelSize: Theme.widget.fontSize
                }
                Row {
                    id: buttons
                    anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                    spacing: 6
                    PillButton {
                        glyph: "󰄬"
                        text: "Accept"
                        on: true
                        onClicked: BluetoothService.answerOffer(offer.modelData.request_id, true)
                    }
                    PillButton {
                        glyph: "󰅖"
                        text: "Refuse"
                        onClicked: BluetoothService.answerOffer(offer.modelData.request_id, false)
                    }
                }
            }
        }
    }
}
