import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import SkinLab

Item {
    id: viewRoot
    signal createRequested()
    signal importRequested()
    signal tutorialRequested()
    signal openRequested(string path)

    Rectangle {
        anchors.fill: parent
        color: "#2E2E2E"
    }

    component SolidBannerButton: Item {
        id: buttonRoot
        property string text: ""
        signal clicked()
        implicitWidth: label.implicitWidth + 36 + 4
        implicitHeight: label.implicitHeight + 24 + 4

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
            id: label
            anchors.centerIn: parent
            text: buttonRoot.text
            color: "#E8F5EC"
            font.pixelSize: 14
            font.bold: true
        }

        MouseArea {
            anchors.fill: parent
            onClicked: buttonRoot.clicked()
        }
    }

    component TextOnlyBannerButton: Item {
        id: textButtonRoot
        property string text: ""
        property int fixedWidth: 0
        property int fixedHeight: 0
        signal clicked()
        implicitWidth: fixedWidth > 0 ? fixedWidth : label.implicitWidth + 36 + 4
        implicitHeight: fixedHeight > 0 ? fixedHeight : label.implicitHeight + 24 + 4

        Text {
            id: label
            anchors.centerIn: parent
            text: textButtonRoot.text
            color: "#EDEDED"
            font.pixelSize: 14
            font.bold: true
        }

        MouseArea {
            anchors.fill: parent
            onClicked: textButtonRoot.clicked()
        }
    }

    Rectangle {
        id: banner
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        height: 205
        color: "#292929"

        Item {
            anchors.fill: parent
            anchors.margins: 20

            SolidBannerButton {
                id: newProjectButton
                text: "New Project"
                anchors.left: parent.left
                anchors.leftMargin: 32
                anchors.top: parent.top
                anchors.topMargin: 45
                onClicked: createRequested()
            }

            TextOnlyBannerButton {
                text: "Import"
                fixedWidth: newProjectButton.width
                fixedHeight: newProjectButton.height
                anchors.left: parent.left
                anchors.leftMargin: 32
                anchors.top: newProjectButton.bottom
                anchors.topMargin: 8
                onClicked: importRequested()
            }

            Column {
                anchors.left: newProjectButton.right
                anchors.leftMargin: 32
                anchors.top: parent.top
                anchors.topMargin: 16
                spacing: 14

                Text {
                    text: "Let's begin!"
                    color: "#EDEDED"
                    font.pixelSize: 18
                    font.bold: true
                }

                Text {
                    text: "Go through our tutorial to find out\nhow everything works."
                    color: "#CCCCCC"
                    font.pixelSize: 14
                }

                SolidBannerButton {
                    text: "Tutorial"
                    onClicked: tutorialRequested()
                }
            }
        }
    }

    Rectangle {
        anchors.top: banner.bottom
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        color: "#2E2E2E"

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 18
            spacing: 10

            RecentProjectsPanel {
                Layout.fillWidth: true
                Layout.fillHeight: true
                model: appController.projectManagerPresenter.recentProjects
                onOpenRequested: function(path) { viewRoot.openRequested(path) }
            }
        }
    }
}
