import QtQuick
import QtQuick.Layouts

Rectangle {
    signal saveRequested()
    signal importRequested()
    signal exportRequested()

    color: "#292929"
    antialiasing: false

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 10
        spacing: 8

        Text { text: "Project"; color: "#EDEDED"; font.bold: true }
        RowLayout {
            Layout.fillWidth: true
            spacing: 8
            SecondaryButton { text: "Import"; onClicked: importRequested() }
            SecondaryButton { text: "Save"; onClicked: saveRequested() }
            PrimaryButton { text: "Export"; onClicked: exportRequested() }
        }
    }
}
