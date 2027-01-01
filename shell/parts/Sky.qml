pragma Singleton

// Words, icons and units for the forecast. The numbers for each kind of
// weather come from the World Meteorological Organization.

import QtQuick
import Quickshell

Singleton {
    readonly property var now: Daemon.weather?.now ?? null
    readonly property bool imperial: {
        const choice = Config.v["weather.units"] ?? "auto";
        return choice === "f" || (choice === "auto" && Qt.locale().measurementSystem === Locale.ImperialUSSystem);
    }

    function kind(code) {
        if (code <= 1)
            return "clear";
        if (code === 2)
            return "some";
        if (code === 3)
            return "cloud";
        if (code <= 48)
            return "fog";
        if ((code >= 71 && code <= 77) || code === 85 || code === 86)
            return "snow";
        return code >= 95 ? "storm" : "rain";
    }
    function icon(code, day) {
        const name = kind(code);
        return { clear: day === false || day === 0 ? "moon" : "sun", some: "sun-cloud", cloud: "cloud", fog: "fog", snow: "snow", rain: "rain", storm: "storm" }[name];
    }
    // Icons get the colour of the thing they show.
    function hue(code) {
        return { clear: 1, some: 1, cloud: 3, fog: 3, snow: 3, rain: 3, storm: 4 }[kind(code)];
    }
    function words(code) {
        const all = {
            0: qsTr("Clear"), 1: qsTr("Mostly clear"), 2: qsTr("Some clouds"), 3: qsTr("Cloudy"), 45: qsTr("Fog"), 48: qsTr("Freezing fog"),
            51: qsTr("Light drizzle"), 53: qsTr("Drizzle"), 55: qsTr("Heavy drizzle"), 56: qsTr("Freezing drizzle"), 57: qsTr("Freezing drizzle"),
            61: qsTr("Light rain"), 63: qsTr("Rain"), 65: qsTr("Heavy rain"), 66: qsTr("Freezing rain"), 67: qsTr("Freezing rain"),
            71: qsTr("Light snow"), 73: qsTr("Snow"), 75: qsTr("Heavy snow"), 77: qsTr("Snow grains"), 80: qsTr("Light showers"), 81: qsTr("Showers"),
            82: qsTr("Heavy showers"), 85: qsTr("Snow showers"), 86: qsTr("Heavy snow showers"), 95: qsTr("Thunderstorm"), 96: qsTr("Thunder and hail"), 97: qsTr("Heavy thunderstorm"), 99: qsTr("Thunder and hail")
        };
        return all[code] ?? "";
    }
    // The forecast always comes in Celsius and km/h.
    function degrees(celsius) {
        if (celsius === null || celsius === undefined)
            return "";
        const text = Math.round(imperial ? celsius * 9 / 5 + 32 : celsius) + "°";
        return text === "-0°" ? "0°" : text;
    }
    function speed(kmh) {
        return imperial ? qsTr("%1 mph").arg(Math.round(kmh * 0.6214)) : qsTr("%1 km/h").arg(Math.round(kmh));
    }
    // What the wallpaper shows when it copies the weather outside.
    readonly property string outside: {
        if (!now)
            return "none";
        const name = kind(now.code);
        if (name === "snow")
            return "snow";
        if (name === "rain" || name === "storm")
            return "rain";
        return name === "clear" && !now.day ? "stars" : "none";
    }
}
