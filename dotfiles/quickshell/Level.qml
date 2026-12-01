import QtQuick

// 0–100 slider; `value` follows the polled state except while dragging (and shortly after), `moved` is throttled
Item {
    id: s
    property int value: 0
    property color accent: Theme.blue
    property int shown: ma.pressed || hold.running ? drag : value
    property int drag: 0
    signal moved(int v)

    implicitHeight: 26
    function at(x) { return Math.round(Math.max(0, Math.min(1, x / width)) * 100); }

    Rectangle {
        id: track
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width
        height: 6
        radius: 3
        color: Theme.surface1
        Rectangle { width: parent.width * s.shown / 100; height: parent.height; radius: 3; color: s.accent }
    }
    Rectangle {
        x: track.width * s.shown / 100 - width / 2
        anchors.verticalCenter: parent.verticalCenter
        width: ma.pressed || ma.containsMouse ? 18 : 16
        height: width
        radius: width / 2
        color: Theme.text
        Behavior on width { NumberAnimation { duration: 90 } }
    }
    Timer { id: throttle; interval: 80; onTriggered: s.moved(s.drag) }
    // keep the dragged value until the next poll catches up
    Timer { id: hold; interval: 1500 }
    MouseArea {
        id: ma
        anchors.fill: parent
        anchors.margins: -4
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onPressed: e => { s.drag = s.at(e.x - 4); throttle.restart(); }
        onPositionChanged: e => { if (pressed) { s.drag = s.at(e.x - 4); if (!throttle.running) throttle.start(); } }
        onReleased: { throttle.stop(); s.moved(s.drag); hold.restart(); }
    }
}
