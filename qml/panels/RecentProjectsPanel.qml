import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Rectangle {
    id: root
    property var model: []
    signal openRequested(string path)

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
                    onClicked: root.openRequested(modelData)
                    cursorShape: Qt.PointingHandCursor
                }
            }
        }

        EmptyState {
            anchors.fill: parent
            visible: grid.count === 0
            title: "No recent projects yet"
        }
    }
}
