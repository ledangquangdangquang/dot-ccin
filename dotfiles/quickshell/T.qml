import QtQuick

Text {
    id: t
    color: Theme.text
    font.family: Theme.font
    font.pixelSize: 16

    // Bold: the font has one weight and Qt does not embolden it, so draw it twice
    Text {
        x: 0.7
        width: t.width
        height: t.height
        text: t.text
        color: t.color
        font: t.font
        elide: t.elide
        horizontalAlignment: t.horizontalAlignment
        verticalAlignment: t.verticalAlignment
    }
}
