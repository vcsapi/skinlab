import QtQuick

Rectangle {
    property string title: "Nothing here"
    color: "#0f172a"
    border.color: "#334155"
    border.width: 1
    radius: 10

    Text {
        anchors.centerIn: parent
        color: "#94a3b8"
        text: parent.title
    }
}
