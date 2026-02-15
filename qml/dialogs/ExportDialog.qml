import QtQuick
import QtCore
import QtQuick.Controls
import QtQuick.Dialogs

FileDialog {
    id: dialog
    signal acceptedPath(string path)
    title: "Export PNG"
    nameFilters: ["PNG files (*.png)"]
    fileMode: FileDialog.SaveFile
    defaultSuffix: "png"
    currentFolder: StandardPaths.writableLocation(StandardPaths.DocumentsLocation)
    onAccepted: acceptedPath(selectedFile.toString().replace("file://", ""))
}
