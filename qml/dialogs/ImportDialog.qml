import QtQuick
import QtQuick.Controls
import QtQuick.Dialogs

FileDialog {
    id: dialog
    signal acceptedPath(string path)
    title: "Import Skin PNG"
    nameFilters: ["PNG files (*.png)"]
    fileMode: FileDialog.OpenFile
    onAccepted: acceptedPath(selectedFile.toString().replace("file://", ""))
}
