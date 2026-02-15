import QtQuick
import QtQuick.Controls

Button {
    id: control
    implicitHeight: 38
    implicitWidth: 120
    font.bold: true
    contentItem: Text {
        text: control.text
        color: "#f8fafc"
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
    }
    background: Rectangle {
        color: control.pressed ? "#0369a1" : "#0284c7"
        radius: 8
    }
}
