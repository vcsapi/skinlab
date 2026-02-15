import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import SkinLab

Rectangle {
    color: "#292929"
    antialiasing: false

    property real angle: 0

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 10

        RowLayout {
            Layout.fillWidth: true
            Text { text: "3D Preview"; color: "#EDEDED"; font.bold: true }
            Item { Layout.fillWidth: true }
            Slider {
                id: rot
                from: -45
                to: 45
                value: 0
                onMoved: angle = value
                Layout.preferredWidth: 140
            }
        }

        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true

            Rectangle {
                anchors.centerIn: parent
                width: Math.min(parent.width, parent.height) * 0.72
                height: width
                color: "#1E1E1E"
                antialiasing: false

                Image {
                    anchors.centerIn: parent
                    width: parent.width * 0.9
                    height: parent.height * 0.9
                    source: appController.editorPresenter.textureDataUrl
                    asynchronous: true
                    retainWhileLoading: true
                    smooth: false
                    fillMode: Image.PreserveAspectFit
                    rotation: angle

                    MouseArea {
                        anchors.fill: parent
                        onPressed: projectPress(mouse)
                        onPositionChanged: if (pressed) projectMove(mouse)
                        onReleased: projectRelease(mouse)

                        function projectPress(mouseEvent) {
                            var px = Math.floor(mouseEvent.x / width * 64)
                            var py = Math.floor(mouseEvent.y / height * (appController.editorPresenter.projectFormat === "64x32" ? 32 : 64))
                            appController.editorPresenter.beginStroke(px, py)
                        }

                        function projectMove(mouseEvent) {
                            var px = Math.floor(mouseEvent.x / width * 64)
                            var py = Math.floor(mouseEvent.y / height * (appController.editorPresenter.projectFormat === "64x32" ? 32 : 64))
                            appController.editorPresenter.continueStroke(px, py)
                        }

                        function projectRelease(mouseEvent) {
                            var px = Math.floor(mouseEvent.x / width * 64)
                            var py = Math.floor(mouseEvent.y / height * (appController.editorPresenter.projectFormat === "64x32" ? 32 : 64))
                            appController.editorPresenter.endStroke(px, py)
                        }
                    }
                }
            }
        }
    }
}
