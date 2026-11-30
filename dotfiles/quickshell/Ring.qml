import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes

ColumnLayout {
    id: r
    property real value: 0
    property color accent: Theme.peach
    property string label

    spacing: 6

    Item {
        Layout.alignment: Qt.AlignHCenter
        implicitWidth: 56
        implicitHeight: 56

        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                strokeColor: Theme.surface0
                strokeWidth: 5
                fillColor: "transparent"
                PathAngleArc { centerX: 28; centerY: 28; radiusX: 25; radiusY: 25; startAngle: 0; sweepAngle: 360 }
            }
            ShapePath {
                strokeColor: r.accent
                strokeWidth: 5
                fillColor: "transparent"
                capStyle: ShapePath.RoundCap
                PathAngleArc {
                    centerX: 28; centerY: 28; radiusX: 25; radiusY: 25
                    startAngle: -90
                    sweepAngle: 360 * Math.max(0, Math.min(r.value, 100)) / 100
                    Behavior on sweepAngle { NumberAnimation { duration: 400; easing.type: Easing.OutCubic } }
                }
            }
        }
        T {
            anchors.centerIn: parent
            text: Math.round(r.value) + "%"
            font.bold: true
            font.pixelSize: 12
        }
    }
    T {
        Layout.alignment: Qt.AlignHCenter
        text: r.label
        color: Theme.overlay0
        font.pixelSize: 11
    }
}
