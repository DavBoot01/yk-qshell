pragma ComponentBehavior: Bound

import QtQuick

import qs.widgets
import qs.services
import qs.containers

// WeatherGadget — now, a glyph and how warm; a click opens it
BarChip {
    menu: WeatherMenu
    content: Component {
        GlyphLabel {
            glyph: WeatherService.available ? WeatherService.glyph(WeatherService.current.kind, WeatherService.current.is_day) : ""
            text: WeatherService.available ? WeatherService.degrees(WeatherService.current.temperature) : ""
        }
    }
}
