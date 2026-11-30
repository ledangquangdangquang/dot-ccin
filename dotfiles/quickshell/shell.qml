// Waybar dropdowns (Hyprland): `qs ipc call dropdown toggle dashboard|power`
// dashboard from the clock, power from the power button; Catppuccin Mocha (Theme.qml)
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland

ShellRoot {
    id: root
    property string open: ""
    property string lastClosed: ""
    property real lastClosedAt: 0

    function focusedScreen() {
        const m = Hyprland.focusedMonitor;
        const screens = Quickshell.screens;
        for (let i = 0; i < screens.length; i++)
            if (m && screens[i].name === m.name)
                return screens[i];
        return screens[0];
    }

    function toggle(name) {
        if (open === name) {
            open = "";
            return;
        }
        // the bar click that dismissed this dropdown (outside click) also sends toggle: don't reopen
        if (lastClosed === name && Date.now() - lastClosedAt < 400)
            return;
        const s = focusedScreen();
        if (name === "dashboard" && !dash.visible) dash.screen = s;
        if (name === "power" && !power.visible) power.screen = s;
        open = name;
    }

    function dismiss() {
        lastClosed = open;
        lastClosedAt = Date.now();
        open = "";
    }

    IpcHandler {
        target: "dropdown"
        function toggle(name: string): void { root.toggle(name); }
        function close(): void { root.open = ""; }
    }

    Dropdown {
        id: dash
        anchors.top: true
        open: root.open === "dashboard"
        onDismissed: root.dismiss()
        Dashboard {
            active: dash.visible
            onCloseRequested: root.open = ""
        }
    }

    Dropdown {
        id: power
        anchors.top: true
        anchors.right: true
        margins.right: 8
        open: root.open === "power"
        onDismissed: root.dismiss()
        Power {
            active: power.visible
            onCloseRequested: root.open = ""
        }
    }
}
