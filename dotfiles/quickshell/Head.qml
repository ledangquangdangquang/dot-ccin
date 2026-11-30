import QtQuick
import QtQuick.Layouts

RowLayout {
    property string icon
    property string title
    property color accent: Theme.text
    property string trailing: ""

    Layout.fillWidth: true
    T {
        text: parent.icon + "  " + parent.title
        color: parent.accent
        font.pixelSize: 11
        font.bold: true
        font.letterSpacing: 2
    }
    Item { Layout.fillWidth: true }
    T {
        text: parent.trailing
        color: Theme.overlay0
        font.pixelSize: 11
    }
}
