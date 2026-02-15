import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Rectangle {
    id: root
    property string title: ""
    property string subtitle: ""
    property string leftActionText: ""
    property string rightActionText: ""
    property string secondRightActionText: ""
    signal leftActionClicked()
    signal rightActionClicked()
    signal secondRightActionClicked()

    color: "#1e293b"
    radius: 10
    implicitHeight: 72

    RowLayout {
        anchors.fill: parent
        anchors.margins: 12

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 2
            Text { text: root.title; color: "#f8fafc"; font.pixelSize: 20; font.bold: true }
            Text { text: root.subtitle; color: "#94a3b8"; font.pixelSize: 12 }
        }

        SecondaryButton {
            visible: leftActionText.length > 0
            text: leftActionText
            onClicked: leftActionClicked()
        }
        PrimaryButton {
            visible: rightActionText.length > 0
            text: rightActionText
            onClicked: rightActionClicked()
        }
        PrimaryButton {
            visible: secondRightActionText.length > 0
            text: secondRightActionText
            onClicked: secondRightActionClicked()
        }
    }
}
