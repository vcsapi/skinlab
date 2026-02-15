import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import SkinLab

Rectangle {
    color: "#1f2937"
    radius: 10
    border.color: "#334155"
    border.width: 1

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 12
        spacing: 10

        Text { text: "Settings"; color: "#f8fafc"; font.bold: true }

        TextField {
            Layout.fillWidth: true
            placeholderText: "Project Name"
            text: appController.newProjectPresenter.projectName
            onTextChanged: appController.newProjectPresenter.projectName = text
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 12

            ComboBox {
                Layout.fillWidth: true
                model: ["64x64", "64x32"]
                currentIndex: appController.newProjectPresenter.format
                onCurrentIndexChanged: appController.newProjectPresenter.format = currentIndex
            }

            ComboBox {
                Layout.fillWidth: true
                model: ["Steve", "Alex"]
                currentIndex: appController.newProjectPresenter.model
                onCurrentIndexChanged: appController.newProjectPresenter.model = currentIndex
            }
        }
    }
}
