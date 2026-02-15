import QtQuick
import QtQuick.Controls

Button {
    id: control
    implicitHeight: 38
    implicitWidth: 120
    contentItem: Text {
        text: control.text
        color: "#cbd5e1"
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
    }
    background: Rectangle {
        color: control.pressed ? "#334155" : "#1e293b"
        border.color: "#475569"
        border.width: 1
        radius: 8
    }
}
