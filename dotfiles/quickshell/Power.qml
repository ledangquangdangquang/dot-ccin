import QtQuick
import QtQuick.Layouts
import Quickshell

Rectangle {
    id: root
    property bool active: false
    signal closeRequested

    color: Qt.alpha(Theme.crust, 0.96)
    border.color: Theme.surface0
    radius: 18
    implicitWidth: 200
    implicitHeight: col.implicitHeight + 20

    Poll {
        id: sys
        command: [Quickshell.shellDir + "/scripts/sys"]
        interval: 60000
        active: root.active
    }

    ColumnLayout {
        id: col
        anchors.fill: parent
        anchors.margins: 10
        spacing: 2

        T {
            Layout.leftMargin: 10
            Layout.bottomMargin: 6
            text: "󰀄 " + (sys.json.user ?? "") + " · up " + (sys.json.uptime ?? "")
            color: Theme.overlay0
            font.pixelSize: 11
        }

        Repeater {
            model: [
                { icon: "󰌾", label: "Lock", action: "lock", accent: Theme.mauve },
                { icon: "󰒲", label: "Suspend", action: "suspend", accent: Theme.sapphire },
                { icon: "󰍃", label: "Logout", action: "logout", accent: Theme.yellow },
                { icon: "󰜉", label: "Reboot", action: "reboot", accent: Theme.peach },
                { icon: "󰐥", label: "Shutdown", action: "shutdown", accent: Theme.red }
            ]
            Rectangle {
                required property var modelData
                Layout.fillWidth: true
                implicitHeight: 34
                radius: 10
                color: ma.containsMouse ? Theme.surface0 : "transparent"
                Behavior on color { ColorAnimation { duration: 120 } }

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 10
                    spacing: 12
                    T { text: modelData.icon; color: modelData.accent; font.pixelSize: 16; Layout.preferredWidth: 18 }
                    T { text: modelData.label; Layout.fillWidth: true }
                }
                MouseArea {
                    id: ma
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        root.closeRequested();
                        // power-menu (modules/power.nix) still confirms logout/reboot/shutdown
                        Quickshell.execDetached(["power-menu", modelData.action]);
                    }
                }
            }
        }
    }
}
