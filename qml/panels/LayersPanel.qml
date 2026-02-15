import QtQuick
import QtQuick.Layouts

Rectangle {
    color: "#292929"
    antialiasing: false
    implicitHeight: 84

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 10
        Text { text: "Layers"; color: "#EDEDED"; font.bold: true }
        Text { text: "MVP: base/overlay wiring ready"; color: "#CCCCCC"; font.pixelSize: 12 }
    }
}
