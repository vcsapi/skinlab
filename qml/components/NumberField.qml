import QtQuick
import QtQuick.Controls

SpinBox {
    id: spin
    from: 1
    to: 255
    stepSize: 1
    editable: true

    contentItem: TextInput {
        text: spin.displayText
        color: "#e2e8f0"
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        validator: spin.validator
        inputMethodHints: Qt.ImhFormattedNumbersOnly
    }

    background: Rectangle {
        color: "#1e293b"
        border.color: "#475569"
        border.width: 1
        radius: 8
    }
}
