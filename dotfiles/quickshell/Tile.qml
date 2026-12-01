import QtQuick
import QtQuick.Layouts

// Quick-settings toggle: click toggles; with `more`, the chevron side opens details
Rectangle {
    id: t
    property string icon
    property string title
    property string sub: ""
    property bool checked: false
    property bool more: false
    property color accent: Theme.blue
    signal toggled
    signal opened

    readonly property color fg: checked ? Theme.crust : Theme.text
    Layout.fillWidth: true
    implicitHeight: 52
    // equal columns in the grid
    Layout.preferredWidth: 100
    radius: 14
    color: checked ? accent : Theme.surface0
    Behavior on color { ColorAnimation { duration: 150 } }

    Rectangle {
        id: main
        anchors { left: parent.left; top: parent.top; bottom: parent.bottom; right: t.more ? chev.left : parent.right }
        radius: t.radius
        color: ma.containsMouse ? Qt.alpha(Theme.text, 0.08) : "transparent"
        scale: ma.pressed ? 0.97 : 1
        Behavior on scale { NumberAnimation { duration: 90 } }
        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 14
            anchors.rightMargin: 8
            spacing: 10
            T { text: t.icon; color: t.fg; font.pixelSize: 17 }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0
                T { Layout.fillWidth: true; text: t.title; color: t.fg; font.bold: true; elide: Text.ElideRight }
                T {
                    Layout.fillWidth: true
                    visible: t.sub !== ""
                    text: t.sub
                    color: t.fg
                    opacity: 0.75
                    font.pixelSize: 11
                    elide: Text.ElideRight
                }
            }
        }
        MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: t.toggled() }
    }

    Rectangle {
        id: chev
        visible: t.more
        width: t.more ? 38 : 0
        anchors { right: parent.right; top: parent.top; bottom: parent.bottom }
        radius: t.radius
        color: cm.containsMouse ? Qt.alpha(Theme.text, 0.08) : "transparent"
        Rectangle { width: 1; anchors { left: parent.left; top: parent.top; bottom: parent.bottom; margins: 12 } color: t.fg; opacity: 0.25 }
        T { anchors.centerIn: parent; text: "󰅂"; color: t.fg; font.pixelSize: 15 }
        MouseArea { id: cm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: t.opened() }
    }
}
