import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import SkinLab

Rectangle {
    color: "#292929"
    antialiasing: false

    property real zoom: 8

    component ZoomButton: Item {
        id: zoomButtonRoot
        property string text: ""
        signal clicked()
        implicitWidth: 24
        implicitHeight: 24

        Rectangle {
            anchors.fill: parent
            color: "#1E1E1E"
            border.color: "#000000"
            border.width: 2
            antialiasing: false

            Rectangle {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.leftMargin: 2
                anchors.rightMargin: 2
                anchors.top: parent.top
                anchors.topMargin: 2
                height: 2
                color: "#FFFFFF"
                opacity: 0.2
                antialiasing: false
            }
        }

        Text {
            anchors.centerIn: parent
            text: zoomButtonRoot.text
            color: "#EDEDED"
            font.bold: true
        }

        MouseArea {
            anchors.fill: parent
            onClicked: zoomButtonRoot.clicked()
        }
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 10
        spacing: 8

        RowLayout {
            Layout.fillWidth: true
            Text { text: "2D Canvas"; color: "#EDEDED"; font.bold: true }
            Item { Layout.fillWidth: true }
            ZoomButton { text: "-"; onClicked: zoom = Math.max(1, zoom - 1) }
            Text { text: zoom.toFixed(0) + "x"; color: "#CCCCCC" }
            ZoomButton { text: "+"; onClicked: zoom = Math.min(24, zoom + 1) }
        }

        Flickable {
            id: flick
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            contentWidth: imageItem.width
            contentHeight: imageItem.height

            Image {
                id: imageItem
                source: appController.editorPresenter.textureDataUrl
                fillMode: Image.Pad
                asynchronous: true
                retainWhileLoading: true
                smooth: false
                mipmap: false
                width: appController.editorPresenter.hasProject
                       ? (appController.editorPresenter.projectFormat === "64x32" ? 64 : 64) * zoom
                       : 0
                height: appController.editorPresenter.hasProject
                        ? (appController.editorPresenter.projectFormat === "64x32" ? 32 : 64) * zoom
                        : 0

                MouseArea {
                    anchors.fill: parent
                    acceptedButtons: Qt.LeftButton
                    onPressed: handlePress(mouse)
                    onPositionChanged: if (pressed) handleMove(mouse)
                    onReleased: handleRelease(mouse)

                    function handlePress(mouseEvent) {
                        var px = Math.floor(mouseEvent.x / zoom)
                        var py = Math.floor(mouseEvent.y / zoom)
                        appController.editorPresenter.beginStroke(px, py)
                    }

                    function handleMove(mouseEvent) {
                        var px = Math.floor(mouseEvent.x / zoom)
                        var py = Math.floor(mouseEvent.y / zoom)
                        appController.editorPresenter.continueStroke(px, py)
                    }

                    function handleRelease(mouseEvent) {
                        var px = Math.floor(mouseEvent.x / zoom)
                        var py = Math.floor(mouseEvent.y / zoom)
                        appController.editorPresenter.endStroke(px, py)
                    }
                }

                Rectangle {
                    visible: appController.editorPresenter.hasSelection
                    x: appController.editorPresenter.selectionX * zoom
                    y: appController.editorPresenter.selectionY * zoom
                    width: appController.editorPresenter.selectionWidth * zoom
                    height: appController.editorPresenter.selectionHeight * zoom
                    color: "transparent"
                    border.color: "#128947"
                    border.width: 2
                    antialiasing: false
                }
            }
        }
    }
}
