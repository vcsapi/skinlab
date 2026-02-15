import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import SkinLab

Item {
    signal backRequested()
    signal createRequested()

    Rectangle { anchors.fill: parent; color: "#111827" }

    ColumnLayout {
        anchors.centerIn: parent
        width: Math.min(parent.width - 80, 700)
        spacing: 16

        AppHeader { title: "New Project"; subtitle: "Choose format and model" }

        NewProjectSettingsPanel { Layout.fillWidth: true }

        TemplatePreviewPanel { Layout.fillWidth: true }

        RowLayout {
            Layout.fillWidth: true
            spacing: 10
            SecondaryButton { text: "Back"; onClicked: backRequested() }
            Item { Layout.fillWidth: true }
            PrimaryButton { text: "Create"; onClicked: createRequested() }
        }
    }
}
