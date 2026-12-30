pragma Singleton

// Names for monitors.

import QtQuick
import Quickshell
import qs.parts

Singleton {
    // "DP-1" -> "Dell U2720Q (DP-1)"
    function title(name) {
        const output = Daemon.outputs[name];
        const maker = (output?.make ?? "").replace(/ (Inc\.?|Corp(oration|\.)?|Co\..*|Ltd\.?)$/i, "");
        const model = output?.model ?? "";
        // Some models already start with the maker's name.
        const both = model.toLowerCase().startsWith(maker.split(" ")[0].toLowerCase()) ? [model] : [maker, model];
        const words = both.filter(word => word && word !== "Unknown").join(" ");
        return words ? words + " (" + name + ")" : name;
    }
}
