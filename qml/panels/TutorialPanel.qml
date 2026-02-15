import QtQuick
import QtQuick.Layouts

Rectangle {
    color: "#111827"
    radius: 10
    border.color: "#334155"
    border.width: 1
    implicitHeight: 100

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 10
        spacing: 4
        Text { text: "Quick Start"; color: "#f8fafc"; font.bold: true }
        Text { text: "1) New/Import  2) Paint  3) Export"; color: "#94a3b8" }
        Text { text: "Tools: B brush, E eraser, I eyedropper, F fill, M mirror"; color: "#94a3b8" }
    }
}
