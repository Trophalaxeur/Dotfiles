pragma Singleton
import Quickshell
import QtQuick

// Cyberdream palette (fg softened to #d8dde6). Reference: hypr/theme.lua, keep in sync.
Singleton {
    readonly property color bg: "#16181a"
    readonly property color bgAlt: "#1e2124"
    readonly property color bgHighlight: "#3c4048"
    readonly property color fg: "#d8dde6"
    readonly property color grey: "#7b8496"
    readonly property color blue: "#5ea1ff"
    readonly property color green: "#5eff6c"
    readonly property color cyan: "#5ef1ff"
    readonly property color red: "#ff6e5e"
    readonly property color yellow: "#f1ff5e"
    readonly property color orange: "#ffbd5e"
    readonly property color purple: "#bd5eff"
    readonly property color magenta: "#ff5ef1"
    readonly property color accent: blue

    readonly property string font: "JetBrainsMono Nerd Font"
    readonly property int fontSize: 14
    readonly property int radius: 10
    readonly property int gap: 8 // same as Hyprland gaps_out
}
