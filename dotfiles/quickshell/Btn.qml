import QtQuick

// Icon button with hover; `round` makes it a filled circle
Rectangle {
    id: b
    property string icon
    property color fg: Theme.text
    property color bg: Theme.surface0
    property color hoverBg: Theme.surface1
    property int size: 15
    property bool round: false
    signal clicked

    implicitWidth: round ? 38 : Math.max(34, label.implicitWidth + 16)
    implicitHeight: round ? 38 : 28
    radius: round ? height / 2 : 10
    color: ma.containsMouse ? hoverBg : bg
    scale: ma.pressed ? 0.92 : 1
    Behavior on color { ColorAnimation { duration: 120 } }
    Behavior on scale { NumberAnimation { duration: 90 } }

    T {
        id: label
        anchors.centerIn: parent
        text: b.icon
        color: b.fg
        font.pixelSize: b.size
    }
    MouseArea {
        id: ma
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: b.clicked()
    }
}
