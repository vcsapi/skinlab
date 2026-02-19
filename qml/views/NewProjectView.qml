import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import SkinLab

Item {
    id: root
    signal backRequested()
    signal createRequested()
    signal chooseImportFileRequested()

    component SetupRadioButton: RadioButton {
        id: control
        implicitHeight: 24

        indicator: Rectangle {
            implicitWidth: 14
            implicitHeight: 14
            x: 0
            y: (parent.height - height) / 2
            radius: 7
            color: "transparent"
            border.color: "#EDEDED"
            border.width: 1

            Rectangle {
                anchors.centerIn: parent
                width: 8
                height: 8
                radius: 4
                color: "#EDEDED"
                visible: control.checked
            }
        }

        contentItem: Text {
            text: control.text
            color: "#EDEDED"
            font.pixelSize: 14
            leftPadding: control.indicator.width + control.spacing
            verticalAlignment: Text.AlignVCenter
        }
    }

    Rectangle {
        anchors.fill: parent
        color: "#2E2E2E"
    }

    component PanelButton: Item {
        id: buttonRoot
        property string text: ""
        property color fillColor: "#128947"
        signal clicked()
        implicitWidth: 140
        implicitHeight: 42

        Rectangle {
            anchors.fill: parent
            color: buttonRoot.fillColor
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
            anchors.centerIn: parent
            text: buttonRoot.text
            color: "#F3F4F6"
            font.pixelSize: 14
            font.bold: true
        }

        MouseArea {
            anchors.fill: parent
            onClicked: buttonRoot.clicked()
        }
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 16
        spacing: 12

        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 48
            color: "#4E4E4E"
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

            Rectangle {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.leftMargin: 2
                anchors.rightMargin: 2
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 2
                height: 2
                color: "#000000"
                opacity: 0.3
                antialiasing: false
            }

            Text {
                anchors.centerIn: parent
                text: "New skin project"
                color: "#F3F4F6"
                font.pixelSize: 16
                font.bold: true
            }
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 12

            Rectangle {
                Layout.preferredWidth: 280
                Layout.fillHeight: true
                color: "#262626"
                border.width: 0
                antialiasing: false

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 12
                    spacing: 10

                    Text {
                        text: "Template"
                        color: "#EDEDED"
                        font.pixelSize: 14
                        font.bold: true
                    }

                    ButtonGroup { id: templateGroup }

                    SetupRadioButton {
                        text: "Blank skin"
                        checked: appController.newProjectPresenter.templateOption === 0
                        ButtonGroup.group: templateGroup
                        onClicked: appController.newProjectPresenter.templateOption = 0
                    }
                    SetupRadioButton {
                        text: "SkinLab default"
                        checked: appController.newProjectPresenter.templateOption === 1
                        ButtonGroup.group: templateGroup
                        onClicked: appController.newProjectPresenter.templateOption = 1
                    }
                    SetupRadioButton {
                        text: "Import from file"
                        checked: appController.newProjectPresenter.templateOption === 2
                        ButtonGroup.group: templateGroup
                        onClicked: appController.newProjectPresenter.templateOption = 2
                    }
                    SetupRadioButton {
                        text: "Import from username"
                        checked: appController.newProjectPresenter.templateOption === 3
                        ButtonGroup.group: templateGroup
                        onClicked: appController.newProjectPresenter.templateOption = 3
                    }

                    TextField {
                        Layout.fillWidth: true
                        visible: appController.newProjectPresenter.templateOption === 2
                        placeholderText: "No file selected"
                        placeholderTextColor: "#9CA3AF"
                        color: "#EDEDED"
                        readOnly: true
                        text: appController.newProjectPresenter.importFilePath
                        background: Rectangle {
                            radius: 2
                            color: "#1D1D1D"
                            border.color: "#4B5563"
                            border.width: 1
                        }
                    }

                    Button {
                        Layout.fillWidth: true
                        visible: appController.newProjectPresenter.templateOption === 2
                        text: "Choose PNG file"
                        onClicked: root.chooseImportFileRequested()
                    }

                    TextField {
                        id: nicknameField
                        Layout.fillWidth: true
                        visible: appController.newProjectPresenter.templateOption === 3
                        placeholderText: "Username"
                        placeholderTextColor: "#9CA3AF"
                        color: "#EDEDED"
                        selectionColor: "#374151"
                        selectedTextColor: "#FFFFFF"
                        background: Rectangle {
                            radius: 2
                            color: "#1D1D1D"
                            border.color: "#4B5563"
                            border.width: 1
                        }
                        text: appController.newProjectPresenter.importUsername
                        onTextChanged: appController.newProjectPresenter.importUsername = text
                        onAccepted: appController.newProjectPresenter.refreshPreview(true)
                    }

                    Item { Layout.fillHeight: true }
                }
            }

            Rectangle {
                Layout.fillWidth: true
                Layout.fillHeight: true
                color: "#262626"
                border.width: 0
                antialiasing: false

                SkinPreview3D {
                    anchors.fill: parent
                    anchors.margins: 8
                    textureSource: appController.newProjectPresenter.previewTextureDataUrl
                    projectFormat: appController.newProjectPresenter.previewFormat
                }

                Text {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    anchors.margins: 12
                    text: appController.newProjectPresenter.previewError
                    visible: text.length > 0
                    color: "#FCA5A5"
                    wrapMode: Text.WordWrap
                    font.pixelSize: 12
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 10

            PanelButton {
                text: "Back"
                fillColor: "#B4232C"
                onClicked: root.backRequested()
            }

            Item { Layout.fillWidth: true }

            PanelButton {
                text: "Create"
                fillColor: "#128947"
                onClicked: root.createRequested()
            }
        }
    }
}
