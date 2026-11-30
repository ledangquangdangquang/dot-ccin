import QtQuick
import QtQuick.Layouts

Rectangle {
    default property alias content: col.data
    property alias spacing: col.spacing

    color: Theme.base
    radius: 14
    implicitWidth: 300
    implicitHeight: col.implicitHeight + 24
    Layout.preferredWidth: 300
    Layout.fillHeight: true

    ColumnLayout {
        id: col
        anchors.fill: parent
        anchors.margins: 12
        anchors.leftMargin: 14
        anchors.rightMargin: 14
        spacing: 8
    }
}
