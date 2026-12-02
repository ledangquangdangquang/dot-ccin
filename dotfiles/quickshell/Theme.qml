pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Catppuccin palette from ~/.config/theme/quickshell.json (theme-switch, modules/theme.nix);
// reloads live when the flavor changes, Mocha until the file is read
Singleton {
    readonly property string font: "GoogleSansCode Nerd Font"
    readonly property color crust: c.crust
    readonly property color mantle: c.mantle
    readonly property color base: c.base
    readonly property color surface0: c.surface0
    readonly property color surface1: c.surface1
    readonly property color overlay0: c.overlay0
    readonly property color subtext0: c.subtext0
    readonly property color text: c.text
    readonly property color red: c.red
    readonly property color peach: c.peach
    readonly property color yellow: c.yellow
    readonly property color green: c.green
    readonly property color teal: c.teal
    readonly property color sapphire: c.sapphire
    readonly property color blue: c.blue
    readonly property color mauve: c.mauve

    property FileView file: FileView {
        path: Quickshell.env("HOME") + "/.config/theme/quickshell.json"
        watchChanges: true
        onFileChanged: reload()
        adapter: JsonAdapter {
            id: c
            property string crust: "#11111b"
            property string mantle: "#181825"
            property string base: "#1e1e2e"
            property string surface0: "#313244"
            property string surface1: "#45475a"
            property string overlay0: "#6c7086"
            property string subtext0: "#a6adc8"
            property string text: "#cdd6f4"
            property string red: "#f38ba8"
            property string peach: "#fab387"
            property string yellow: "#f9e2af"
            property string green: "#a6e3a1"
            property string teal: "#94e2d5"
            property string sapphire: "#74c7ec"
            property string blue: "#89b4fa"
            property string mauve: "#cba6f7"
        }
    }
}
