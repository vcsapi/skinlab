import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Rectangle {
    property string projectPath: ""
    signal openRequested(string path)

    color: "#1e293b"
    radius: 8
    border.color: "#334155"
    border.width: 1
    implicitHeight: 56

    RowLayout {
        anchors.fill: parent
        anchors.margins: 8

        Text {
            Layout.fillWidth: true
            color: "#e2e8f0"
            text: projectPath
            elide: Text.ElideMiddle
        }

        PrimaryButton {
            text: "Open"
            onClicked: openRequested(projectPath)
        }
    }
}
