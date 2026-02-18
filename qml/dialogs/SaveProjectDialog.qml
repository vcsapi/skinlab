import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Dialogs

Dialog {
    id: dialog
    title: "Save Project"
    modal: true
    standardButtons: Dialog.Ok | Dialog.Discard | Dialog.Cancel

    property string initialProjectName: ""
    property string selectedFolderPath: ""
    signal acceptedSave(string path, string projectName)
    signal discardedSave()

    onOpened: {
        if (projectNameField.text.length === 0) {
            projectNameField.text = initialProjectName
        }
        var discardButton = standardButton(Dialog.Discard)
        if (discardButton) {
            discardButton.text = "Don't save"
        }
    }

    onAccepted: {
        acceptedSave(selectedFolderPath, projectNameField.text)
    }
    onDiscarded: discardedSave()

    contentItem: ColumnLayout {
        spacing: 10

        Label { text: "Project name" }
        TextField {
            id: projectNameField
            placeholderText: "My Skin"
            Layout.preferredWidth: 360
        }

        Label { text: "Folder" }
        RowLayout {
            spacing: 8
            TextField {
                Layout.fillWidth: true
                readOnly: true
                text: dialog.selectedFolderPath
                placeholderText: "Choose a folder"
            }
            Button {
                text: "Browse"
                onClicked: folderPicker.open()
            }
        }
    }

    FolderDialog {
        id: folderPicker
        title: "Choose Project Folder"
        onAccepted: {
            dialog.selectedFolderPath = selectedFolder.toString().replace("file://", "")
        }
    }
}
