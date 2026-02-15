import QtQuick
import QtQuick.Controls

Dialog {
    id: dialog
    title: "Recovery"
    modal: true
    implicitWidth: 420
    standardButtons: Dialog.Yes | Dialog.No
    signal restoreRequested()
    signal discardRequested()

    onAccepted: restoreRequested()
    onRejected: discardRequested()

    contentItem: Text {
        text: "An autosave snapshot was found from a previous session. Restore it now?"
        color: "#111827"
        wrapMode: Text.WordWrap
        width: 360
    }
}
