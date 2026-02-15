import QtQuick
import QtQuick.Layouts

Rectangle {
    color: "#292929"
    antialiasing: false
    implicitHeight: 84

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 10
        Text { text: "Parts"; color: "#EDEDED"; font.bold: true }
        Text { text: "Head, torso, arms, legs visibility (MVP placeholder)"; color: "#CCCCCC"; font.pixelSize: 12 }
    }
}
