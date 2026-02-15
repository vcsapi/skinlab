import QtQuick
import QtQuick.Controls

Dialog {
    id: dialog
    property string message: ""
    title: "Validation Error"
    modal: true
    standardButtons: Dialog.Ok

    contentItem: Text {
        text: dialog.message
        wrapMode: Text.WordWrap
        color: "#111827"
        width: 360
    }
}
