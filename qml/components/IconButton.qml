import QtQuick
import QtQuick.Controls

Button {
    implicitWidth: 34
    implicitHeight: 34
    background: Rectangle {
        color: parent.pressed ? "#334155" : "#1e293b"
        radius: 8
        border.color: "#475569"
        border.width: 1
    }
}
