import QtQuick

Rectangle {
    property string label: ""
    color: "#1e293b"
    radius: 8
    border.color: "#334155"
    border.width: 1
    implicitHeight: 64
    implicitWidth: 160

    Text {
        anchors.centerIn: parent
        text: label
        color: "#cbd5e1"
    }
}
