import QtQuick
import QtQuick.Layouts

Rectangle {
    color: "#292929"
    antialiasing: false
    implicitHeight: 86

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 10
        Text { text: "Pose"; color: "#EDEDED"; font.bold: true }
        Text { text: "Idle / Walk / T-Pose (visual placeholder)"; color: "#CCCCCC"; font.pixelSize: 12 }
    }
}
