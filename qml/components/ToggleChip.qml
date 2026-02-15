import QtQuick
import QtQuick.Controls

Button {
    id: chip
    property bool selected: false
    checkable: true
    checked: chip.selected
    implicitHeight: 34
    implicitWidth: 90

    background: Rectangle {
        color: chip.down || chip.checked ? "#0284c7" : "#1e293b"
        border.color: chip.checked ? "#38bdf8" : "#475569"
        border.width: 1
        radius: 16
    }

    contentItem: Text {
        text: chip.text
        color: "#e2e8f0"
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
    }
}
