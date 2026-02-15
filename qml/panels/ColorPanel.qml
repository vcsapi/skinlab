import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import SkinLab

Rectangle {
    id: panel
    color: "#111827"
    radius: 10
    border.color: "#334155"
    border.width: 1

    property int r: 255
    property int g: 255
    property int b: 255
    property int a: 255

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 10
        spacing: 8

        Text { text: "Color"; color: "#f8fafc"; font.bold: true }

        ColorSwatch {
            Layout.preferredWidth: 64
            Layout.preferredHeight: 34
            swatchColor: Qt.rgba(panel.r / 255, panel.g / 255, panel.b / 255, panel.a / 255)
        }

        RowLayout {
            spacing: 8
            Repeater {
                model: ["R", "G", "B", "A"]
                delegate: Text { text: modelData; color: "#cbd5e1" }
            }
        }

        RowLayout {
            spacing: 8
            NumberField { value: panel.r; onValueChanged: panel.r = value }
            NumberField { value: panel.g; onValueChanged: panel.g = value }
            NumberField { value: panel.b; onValueChanged: panel.b = value }
            NumberField { value: panel.a; onValueChanged: panel.a = value }
        }

        PrimaryButton {
            text: "Apply"
            onClicked: appController.editorPresenter.setColor(panel.r, panel.g, panel.b, panel.a)
        }
    }

    Connections {
        target: appController.editorPresenter
        function onSelectedColorChanged(nr, ng, nb, na) {
            panel.r = nr
            panel.g = ng
            panel.b = nb
            panel.a = na
        }
    }
}
