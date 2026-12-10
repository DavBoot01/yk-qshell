pragma ComponentBehavior: Bound

import QtQuick

import qs.services
import qs.containers
import qs.modules.weather

// WeatherGadget — now, a glyph and how warm; a click opens it
BarChip {
    panelId:        "center-overlay"
    panelContentId: "weather"
    panelContent:   WeatherMenu.content
    content: Component {
        GlyphLabel {
            glyph: WeatherService.available ? WeatherService.glyph(WeatherService.current.kind, WeatherService.current.is_day) : ""
            text: WeatherService.available ? WeatherService.degrees(WeatherService.current.temperature) : ""
        }
    }
}
