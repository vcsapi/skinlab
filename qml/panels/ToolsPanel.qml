import QtQuick
import QtQuick.Layouts
import SkinLab

Rectangle {
    color: "#111827"
    radius: 10
    border.color: "#334155"
    border.width: 1

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 10
        spacing: 8

        Text { text: "Tools"; color: "#f8fafc"; font.bold: true }

        RowLayout {
            spacing: 6
            ToggleChip { text: "Brush"; selected: appController.editorPresenter.activeTool === "Brush"; onClicked: appController.editorPresenter.setTool("Brush") }
            ToggleChip { text: "Eraser"; selected: appController.editorPresenter.activeTool === "Eraser"; onClicked: appController.editorPresenter.setTool("Eraser") }
            ToggleChip { text: "Fill"; selected: appController.editorPresenter.activeTool === "Fill"; onClicked: appController.editorPresenter.setTool("Fill") }
        }

        RowLayout {
            spacing: 6
            ToggleChip { text: "Pick"; selected: appController.editorPresenter.activeTool === "Eyedropper"; onClicked: appController.editorPresenter.setTool("Eyedropper") }
            ToggleChip { text: "Replace"; selected: appController.editorPresenter.activeTool === "Replace Color"; onClicked: appController.editorPresenter.setTool("Replace") }
            ToggleChip { text: "Mirror"; selected: appController.editorPresenter.mirrorEnabled; onClicked: appController.editorPresenter.setMirrorEnabled(!appController.editorPresenter.mirrorEnabled) }
        }

        RowLayout {
            spacing: 8
            Text { text: "Brush"; color: "#cbd5e1" }
            NumberField { value: appController.editorPresenter.brushSize; to: 16; onValueChanged: appController.editorPresenter.setBrushSize(value) }
            Text { text: "Tolerance"; color: "#cbd5e1" }
            NumberField { value: appController.editorPresenter.tolerance; to: 255; onValueChanged: appController.editorPresenter.setTolerance(value) }
        }

        RowLayout {
            spacing: 8
            ToggleChip { text: "Fill Area"; selected: appController.editorPresenter.fillContiguous; onClicked: appController.editorPresenter.setFillContiguous(true) }
            ToggleChip { text: "Fill All"; selected: !appController.editorPresenter.fillContiguous; onClicked: appController.editorPresenter.setFillContiguous(false) }
        }
    }
}
