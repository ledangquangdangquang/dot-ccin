import QtQuick
import QtQuick.Layouts
import Quickshell

// Quick settings (GNOME-style) under waybar's power button; state from scripts/quick
Rectangle {
    id: root
    property bool active: false
    property bool powerOpen: false
    readonly property var q: quick.json
    readonly property string scripts: Quickshell.shellDir + "/scripts/"
    signal closeRequested

    onActiveChanged: active ? quick.running = true : powerOpen = false

    color: Qt.alpha(Theme.crust, 0.96)
    border.color: Theme.surface0
    radius: 18
    implicitWidth: 380
    implicitHeight: col.implicitHeight + 28

    Poll { id: sys; command: [root.scripts + "sys"]; interval: 60000; active: root.active }
    // keeps polling (slowly) while hidden so opening shows current state instead of the last one
    Poll { id: quick; command: [root.scripts + "quick"]; interval: root.active ? 2000 : 10000 }
    // actions run detached: re-read state once they had time to apply
    Timer { id: refresh; interval: 400; onTriggered: quick.running = true }

    function run(cmd) {
        Quickshell.execDetached(cmd);
        refresh.restart();
    }
    // popups / pickers: close the dropdown first so it doesn't cover them
    function launch(cmd) {
        root.closeRequested();
        Quickshell.execDetached(["sh", "-c", "sleep 0.25; exec \"$@\"", "sh"].concat(cmd));
    }

    ColumnLayout {
        id: col
        anchors.fill: parent
        anchors.margins: 14
        spacing: 12

        // battery · screenshot / settings / lock / power
        RowLayout {
            Layout.fillWidth: true
            spacing: 8
            Rectangle {
                visible: (root.q.bat ?? "") !== ""
                implicitWidth: batText.implicitWidth + 24
                implicitHeight: 38
                radius: 19
                color: Theme.surface0
                T {
                    id: batText
                    anchors.centerIn: parent
                    text: (root.q.batst === "Charging" ? "󰂄 " : "󰁹 ") + (root.q.bat ?? "") + "%"
                    color: Number(root.q.bat) <= 20 && root.q.batst !== "Charging" ? Theme.red : Theme.text
                }
            }
            Item { Layout.fillWidth: true }
            Btn { round: true; icon: "󰹑"; onClicked: root.launch(["screenshot", "region"]) }
            Btn { round: true; icon: "󰒓"; onClicked: root.launch(["env", "XDG_CURRENT_DESKTOP=GNOME", "gnome-control-center"]) }
            Btn { round: true; icon: "󰌾"; onClicked: root.launch(["power-menu", "lock"]) }
            Btn {
                round: true
                icon: "󰐥"
                fg: root.powerOpen ? Theme.crust : Theme.red
                bg: root.powerOpen ? Theme.red : Theme.surface0
                hoverBg: root.powerOpen ? Theme.red : Theme.surface1
                onClicked: root.powerOpen = !root.powerOpen
            }
        }

        // power actions (power-menu still confirms logout/reboot/shutdown)
        ColumnLayout {
            visible: root.powerOpen
            Layout.fillWidth: true
            spacing: 2
            Repeater {
                model: [
                    { icon: "󰒲", label: "Suspend", action: "suspend", accent: Theme.sapphire },
                    { icon: "󰍃", label: "Log Out", action: "logout", accent: Theme.yellow },
                    { icon: "󰜉", label: "Restart", action: "reboot", accent: Theme.peach },
                    { icon: "󰐥", label: "Power Off", action: "shutdown", accent: Theme.red }
                ]
                Rectangle {
                    required property var modelData
                    Layout.fillWidth: true
                    implicitHeight: 34
                    radius: 10
                    color: pma.containsMouse ? Theme.surface0 : "transparent"
                    Behavior on color { ColorAnimation { duration: 120 } }
                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 12
                        spacing: 12
                        T { text: modelData.icon; color: modelData.accent; font.pixelSize: 16; Layout.preferredWidth: 18 }
                        T { text: modelData.label; Layout.fillWidth: true }
                    }
                    MouseArea {
                        id: pma
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.launch(["power-menu", modelData.action])
                    }
                }
            }
        }

        // volume (icon mutes, chevron: output picker) and brightness
        RowLayout {
            Layout.fillWidth: true
            spacing: 10
            Btn {
                icon: root.q.mute ? "󰝟" : "󰕾"
                fg: root.q.mute ? Theme.red : Theme.text
                bg: "transparent"
                onClicked: root.run(["pactl", "set-sink-mute", "@DEFAULT_SINK@", "toggle"])
            }
            Level {
                Layout.fillWidth: true
                value: Math.min(100, root.q.vol ?? 0)
                accent: root.q.mute ? Theme.overlay0 : Theme.blue
                onMoved: v => root.run(["pactl", "set-sink-volume", "@DEFAULT_SINK@", v + "%"])
            }
            Btn { icon: "󰅂"; bg: "transparent"; onClicked: root.launch(["audio-menu"]) }
        }
        RowLayout {
            Layout.fillWidth: true
            spacing: 10
            Btn { icon: "󰃠"; bg: "transparent"; hoverBg: "transparent" }
            Level {
                Layout.fillWidth: true
                value: root.q.bright ?? 0
                accent: Theme.yellow
                // keep a dim floor: 0% turns the panel black
                onMoved: v => root.run([root.scripts + "quick", "bright", Math.max(1, v)])
            }
            Item { implicitWidth: 34 }
        }

        GridLayout {
            Layout.fillWidth: true
            columns: 2
            columnSpacing: 10
            rowSpacing: 10

            Tile {
                icon: root.q.wifi ? "󰖩" : "󰖪"
                title: "Wi-Fi"
                sub: root.q.wifi ? (root.q.ssid || "Not connected") : "Off"
                checked: root.q.wifi ?? false
                more: true
                onToggled: root.run([root.scripts + "quick", "wifi"])
                onOpened: root.launch(["float-term", "wifitui", "wifitui"])
            }
            Tile {
                icon: root.q.bt ? "󰂯" : "󰂲"
                title: "Bluetooth"
                sub: root.q.bt ? (root.q.btdev || "On") : "Off"
                checked: root.q.bt ?? false
                more: true
                onToggled: root.run([root.scripts + "quick", "bt"])
                onOpened: root.launch(["float-term", "bluetui", "bluetui"])
            }
            Tile {
                readonly property var names: ({ "power-saver": "Power Saver", "balanced": "Balanced", "performance": "Performance" })
                icon: root.q.profile === "performance" ? "󰓅" : root.q.profile === "power-saver" ? "󰌪" : "󰾅"
                title: "Power Mode"
                sub: names[root.q.profile] ?? ""
                checked: root.q.profile !== "balanced"
                accent: root.q.profile === "performance" ? Theme.peach : Theme.green
                onToggled: root.run([root.scripts + "quick", "profile"])
            }
            Tile {
                icon: "󰖔"
                title: "Night Light"
                sub: root.q.night ? root.q.night + "K" : "Off"
                checked: (root.q.night ?? "") !== ""
                accent: Theme.peach
                onToggled: root.run(["system-control", "night-light"])
            }
            Tile {
                icon: root.q.dnd ? "󰂛" : "󰂚"
                title: "Do Not Disturb"
                checked: root.q.dnd ?? false
                accent: Theme.mauve
                onToggled: root.run(["system-control", "dnd"])
            }
            Tile {
                icon: "󰀝"
                title: "Airplane Mode"
                checked: root.q.air ?? false
                accent: Theme.sapphire
                onToggled: root.run(["system-control", "airplane"])
            }
            Tile {
                icon: "󰏘"
                title: "Grayscale"
                checked: root.q.gray ?? false
                accent: Theme.overlay0
                onToggled: root.run(["grayscale-toggle"])
            }
            Tile {
                icon: "󰌌"
                title: "Tiếng Việt"
                sub: root.q.ime ? "Lotus" : "English"
                checked: root.q.ime ?? false
                accent: Theme.teal
                onToggled: root.run([root.scripts + "quick", "ime"])
            }
        }

        T {
            Layout.alignment: Qt.AlignHCenter
            text: "󰀄 " + (sys.json.user ?? "") + " · up " + (sys.json.uptime ?? "")
            color: Theme.overlay0
            font.pixelSize: 11
        }
    }
}
