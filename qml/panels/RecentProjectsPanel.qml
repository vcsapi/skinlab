import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Rectangle {
    id: root
    property var model: []
    property string contextProjectPath: ""
    signal openRequested(string path)
    signal tutorialRequested()

    color: "transparent"
    radius: 0
    border.width: 0

    function baseName(path) {
        var normalized = String(path).replace(/\\\\/g, "/")
        var parts = normalized.split("/")
        return parts.length > 0 ? parts[parts.length - 1] : String(path)
    }

    Item {
        anchors.fill: parent
        anchors.margins: 10

        Menu {
            id: projectContextMenu

            MenuItem {
                text: "Open"
                onTriggered: {
                    if (root.contextProjectPath.length > 0) {
                        root.openRequested(root.contextProjectPath)
                    }
                }
            }
            MenuItem {
                text: "Delete"
                onTriggered: {
                    if (root.contextProjectPath.length > 0) {
                        appController.projectManagerPresenter.deleteProject(root.contextProjectPath)
                    }
                }
            }
            MenuItem {
                text: "Duplicate"
                onTriggered: {
                    if (root.contextProjectPath.length > 0) {
                        appController.projectManagerPresenter.duplicateProject(root.contextProjectPath)
                    }
                }
            }
        }

        GridView {
            id: grid
            anchors.fill: parent
            clip: true
            model: root.model
            cellWidth: 172
            cellHeight: 206

            delegate: Item {
                width: grid.cellWidth
                height: grid.cellHeight

                Column {
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.top: parent.top
                    anchors.topMargin: 8
                    spacing: 8

                    Image {
                        id: previewImage
                        width: 128
                        height: 128
                        source: "file://" + modelData + "/skin.png"
                        fillMode: Image.PreserveAspectCrop
                        smooth: false
                        mipmap: false

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.openRequested(modelData)
                        }
                    }

                    Text {
                        width: 128
                        text: root.baseName(modelData)
                        color: "#E0E0E0"
                        font.pixelSize: 13
                        elide: Text.ElideRight
                        horizontalAlignment: Text.AlignHCenter
                    }
                }

                MouseArea {
                    id: mouseArea
                    anchors.fill: parent
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    onClicked: function(mouse) {
                        root.contextProjectPath = modelData
                        if (mouse.button === Qt.LeftButton) {
                            root.openRequested(modelData)
                        }
                    }
                    onPressed: function(mouse) {
                        if (mouse.button !== Qt.RightButton) {
                            return
                        }
                        root.contextProjectPath = modelData
                        var point = mouseArea.mapToItem(root, mouse.x, mouse.y)
                        projectContextMenu.x = point.x
                        projectContextMenu.y = point.y
                        projectContextMenu.open()
                    }
                    cursorShape: Qt.PointingHandCursor
                }
            }
        }

        Column {
            anchors.centerIn: parent
            visible: grid.count === 0
            spacing: 10

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: "Let's begin!"
                color: "#EDEDED"
                font.pixelSize: 18
                font.bold: true
            }

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: "Go through our tutorial to find out how everything works."
                color: "#A8A8A8"
                font.pixelSize: 14
                horizontalAlignment: Text.AlignHCenter
            }

            Item {
                anchors.horizontalCenter: parent.horizontalCenter
                implicitWidth: actionLabel.implicitWidth + 36 + 4
                implicitHeight: actionLabel.implicitHeight + 24 + 4

                Rectangle {
                    anchors.fill: parent
                    color: "#128947"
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
                        opacity: 0.25
                        antialiasing: false
                    }

                    Rectangle {
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.leftMargin: 2
                        anchors.rightMargin: 2
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: 2
                        height: 2
                        color: "#000000"
                        opacity: 0.25
                        antialiasing: false
                    }
                }

                Text {
                    id: actionLabel
                    anchors.centerIn: parent
                    text: "Tutorial"
                    color: "#E8F5EC"
                    font.pixelSize: 14
                    font.bold: true
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.tutorialRequested()
                }
            }
        }
    }
}
