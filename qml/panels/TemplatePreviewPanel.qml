import QtQuick
import QtQuick.Layouts

Rectangle {
    color: "#1f2937"
    radius: 10
    border.color: "#334155"
    border.width: 1
    implicitHeight: 96

    RowLayout {
        anchors.fill: parent
        anchors.margins: 12
        spacing: 12
        Text { text: "Templates"; color: "#f8fafc"; font.bold: true }
        TemplateCard { label: "Blank 64x64" }
        TemplateCard { label: "Blank 64x32" }
        TemplateCard { label: "Steve" }
        TemplateCard { label: "Alex" }
    }
}
