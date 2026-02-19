import QtQuick
import QtQuick.Window
import QtCore
import QtQuick.Controls
import QtQuick.Dialogs
import QtQuick.Layouts
import SkinLab

ApplicationWindow {
    id: root
    width: 1320
    height: 860
    visible: true
    title: "SkinLab MVP"
    color: "#111827"
    readonly property color topMenuBackground: "#1D1D1D"
    readonly property color topMenuBorder: "#2a2a2a"
    property bool pendingProjectManagerNavigation: false
    property bool show3DButton: true
    property bool showOverlayButton: true
    property bool showScaleLabels: true
    property bool showCoordinateLabel: true
    Settings {
        category: "GeneralSettings"
        property alias show3DButton: root.show3DButton
        property alias showOverlayButton: root.showOverlayButton
        property alias showScaleLabels: root.showScaleLabels
        property alias showCoordinateLabel: root.showCoordinateLabel
    }

    function openProjectManagerWithSave() {
        if (appController.router.currentView !== 2) {
            appController.router.goToProjectManager()
            return
        }

        if (appController.editorPresenter.projectPath.length > 0) {
            if (appController.editorPresenter.saveProject("", appController.editorPresenter.projectName)) {
                appController.router.goToProjectManager()
            }
            return
        }

        pendingProjectManagerNavigation = true
        saveDialog.open()
    }

    menuBar: MenuBar {
        id: topMenuBar
        background: Rectangle {
            color: root.topMenuBackground
            border.color: root.topMenuBorder
            border.width: 1
        }
        delegate: MenuBarItem {
            id: topMenuItem
            menu: modelData
            readonly property bool isBrandMenu: topMenuItem.text.trim().length === 0
            contentItem: Item {
                implicitWidth: topMenuItem.isBrandMenu ? 26 : menuText.implicitWidth
                implicitHeight: topMenuItem.isBrandMenu ? 18 : menuText.implicitHeight

                Image {
                    anchors.centerIn: parent
                    width: 18
                    height: 18
                    visible: topMenuItem.isBrandMenu
                    source: "qrc:/qt/qml/SkinLab/assets/icons/app/Logo.svg"
                    fillMode: Image.PreserveAspectFit
                }

                Text {
                    id: menuText
                    anchors.centerIn: parent
                    visible: !topMenuItem.isBrandMenu
                    text: topMenuItem.text
                    color: "#ffffff"
                    font.pixelSize: 14
                    verticalAlignment: Text.AlignVCenter
                }
            }
            background: Rectangle {
                color: "transparent"
            }
        }
        Menu {
            title: " "
            Action {
                text: "Github"
                onTriggered: Qt.openUrlExternally("https://github.com/vcsapi/skinlab")
            }
            Action {
                text: "Donation alerts"
                onTriggered: Qt.openUrlExternally("https://www.donationalerts.com/r/clotm")
            }
        }
        Menu {
            title: "File"
            Action {
                text: "Import project"
                shortcut: "Ctrl+O"
                onTriggered: openImportDialog.open()
            }
            Action {
                text: "Import"
                shortcut: "Ctrl+I"
                onTriggered: importDialog.open()
            }
            Action {
                text: "Import by nickname"
                shortcut: "Ctrl+U"
                onTriggered: importByNicknameDialog.open()
            }
            Action {
                text: "Export"
                shortcut: "Ctrl+Shift+E"
                onTriggered: exportDialog.open()
            }
        }
        Menu {
            title: "Project"
            Action {
                text: "Create a new one"
                shortcut: "Ctrl+N"
                onTriggered: appController.startNewProject()
            }
            Action {
                text: "Save"
                shortcut: "Ctrl+S"
                onTriggered: {
                    if (appController.editorPresenter.projectPath.length > 0) {
                        appController.editorPresenter.saveProject("", appController.editorPresenter.projectName)
                    } else {
                        saveDialog.open()
                    }
                }
            }
            Action {
                text: "Open the Project manager"
                shortcut: "Shift+0"
                onTriggered: openProjectManagerWithSave()
            }
        }
        Menu {
            title: "Settings"
            Action {
                text: "Project Settings"
                onTriggered: {
                    projectSettingsWindow.show()
                    projectSettingsWindow.requestActivate()
                }
            }
            Action {
                text: "General settings"
                onTriggered: {
                    generalSettingsWindow.show()
                    generalSettingsWindow.requestActivate()
                }
            }
        }
    }

    SaveProjectDialog {
        id: saveDialog
        initialProjectName: appController.editorPresenter.projectName
        selectedFolderPath: appController.editorPresenter.projectPath
        onAcceptedSave: function(path, projectName) {
            if (appController.editorPresenter.saveProject(path, projectName)
                    && pendingProjectManagerNavigation) {
                appController.router.goToProjectManager()
            }
            pendingProjectManagerNavigation = false
        }
        onDiscardedSave: {
            if (pendingProjectManagerNavigation) {
                appController.router.goToProjectManager()
            }
            pendingProjectManagerNavigation = false
        }
        onRejected: pendingProjectManagerNavigation = false
    }
    ExportDialog {
        id: exportDialog
        onAcceptedPath: function(path) { appController.editorPresenter.exportPng(path) }
    }
    ImportDialog {
        id: importDialog
        onAcceptedPath: function(path) {
            if (appController.editorPresenter.importPng(path)) {
                appController.router.goToEditor()
            }
        }
    }
    FileDialog {
        id: openImportDialog
        title: "Open Project or Import PNG"
        fileMode: FileDialog.OpenFile
        nameFilters: ["SkinLab project metadata (project.json)", "PNG files (*.png)"]
        onAccepted: {
            var selectedPath = selectedFile.toString().replace("file://", "")
            var normalized = selectedPath.toLowerCase()
            if (normalized.endsWith("/project.json")) {
                var projectDir = selectedPath.substring(0, selectedPath.length - "/project.json".length)
                if (appController.editorPresenter.openProject(projectDir)) {
                    appController.router.goToEditor()
                }
                return
            }
            if (normalized.endsWith(".png")) {
                if (appController.editorPresenter.importPng(selectedPath)) {
                    appController.router.goToEditor()
                }
                return
            }
            appController.editorPresenter.openProject(selectedPath)
        }
    }
    FileDialog {
        id: newProjectImportDialog
        title: "Choose Skin PNG"
        fileMode: FileDialog.OpenFile
        nameFilters: ["PNG files (*.png)"]
        onAccepted: {
            appController.newProjectPresenter.importFilePath = selectedFile.toString().replace("file://", "")
        }
    }
    FolderDialog {
        id: projectPathDialog
        title: "Choose New Project Location"
        onAccepted: {
            var selectedPath = selectedFolder.toString().replace("file://", "")
            if (selectedPath.length === 0) {
                return
            }
            appController.editorPresenter.saveProject(selectedPath, appController.editorPresenter.projectName)
        }
    }
    Dialog {
        id: importByNicknameDialog
        title: "Import by nickname"
        modal: true
        standardButtons: Dialog.Ok | Dialog.Cancel
        onAccepted: {
            if (appController.editorPresenter.importPngByNickname(nicknameField.text)) {
                appController.router.goToEditor()
                nicknameField.text = ""
            }
        }

        contentItem: ColumnLayout {
            spacing: 8
            Text {
                color: "#111827"
                text: "Enter a Minecraft nickname to import its skin from Mojang services."
                wrapMode: Text.WordWrap
            }
            TextField {
                id: nicknameField
                placeholderText: "Nickname"
                placeholderTextColor: "#6B7280"
                color: "#111827"
                selectionColor: "#BFDBFE"
                selectedTextColor: "#111827"
                background: Rectangle {
                    radius: 2
                    color: "#F9FAFB"
                    border.color: "#D1D5DB"
                    border.width: 1
                }
            }
        }
    }
    Dialog {
        id: tutorialDialog
        title: "Quick Tutorial"
        modal: true
        width: 520
        standardButtons: Dialog.Ok | Dialog.Cancel
        onAccepted: appController.startNewProject()
        onOpened: {
            var createButton = standardButton(Dialog.Ok)
            if (createButton) {
                createButton.text = "Create New Project"
            }
            var closeButton = standardButton(Dialog.Cancel)
            if (closeButton) {
                closeButton.text = "Close"
            }
        }
        contentItem: ColumnLayout {
            spacing: 8
            Text {
                color: "#111827"
                text: "SkinLab is a Minecraft skin editor. You can create or import a skin, paint it in 2D, and preview changes in 3D."
                wrapMode: Text.WordWrap
                Layout.fillWidth: true
            }
            Text {
                color: "#111827"
                text: "How to use it:\n1. Start a new project or import a PNG.\n2. Choose a tool and paint on the canvas.\n3. Use layers, undo/redo, and mirror mode to speed up edits.\n4. Export the final PNG when you are done."
                wrapMode: Text.WordWrap
                Layout.fillWidth: true
            }
            Text {
                color: "#111827"
                text: "Tip: Open the keyboard shortcuts panel in the editor with Ctrl+?."
                wrapMode: Text.WordWrap
                Layout.fillWidth: true
            }
            Text {
                color: "#111827"
                text: "Would you like to create a new project now?"
                font.bold: true
                wrapMode: Text.WordWrap
                Layout.fillWidth: true
            }
        }
    }
    Window {
        id: projectSettingsWindow
        title: "Project Settings"
        transientParent: root
        modality: Qt.ApplicationModal
        flags: Qt.Dialog
        color: "#1F1F1F"
        width: 460
        height: 360
        visible: false

        component ProjectActionButton: Item {
            id: projectButtonRoot
            property string text: ""
            property color fillColor: "#EAB308"
            property bool actionEnabled: true
            signal clicked()
            implicitWidth: label.implicitWidth + 36 + 4
            implicitHeight: label.implicitHeight + 24 + 4

            Rectangle {
                anchors.fill: parent
                color: projectButtonRoot.fillColor
                border.color: "#000000"
                border.width: 2
                antialiasing: false

                Rectangle {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.leftMargin: 2
                    anchors.rightMargin: 2
                    anchors.top: parent.top
                    anchors.topMargin: 2
                    height: 2
                    color: "#FFFFFF"
                    opacity: 0.22
                    antialiasing: false
                }

                Rectangle {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.leftMargin: 2
                    anchors.rightMargin: 2
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: 2
                    height: 2
                    color: "#000000"
                    opacity: 0.20
                    antialiasing: false
                }
            }

            Text {
                id: label
                anchors.centerIn: parent
                text: projectButtonRoot.text
                color: "#FFFFFF"
                font.pixelSize: 14
                font.bold: true
            }

            MouseArea {
                anchors.fill: parent
                enabled: projectButtonRoot.actionEnabled
                onClicked: projectButtonRoot.clicked()
            }
        }

        Shortcut {
            sequence: "Esc"
            context: Qt.WindowShortcut
            onActivated: projectSettingsWindow.close()
        }

        Rectangle {
            anchors.fill: parent
            color: "transparent"
            border.color: "#353535"
            border.width: 1
        }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 16
            spacing: 12

            Text {
                text: "Project"
                color: "#FFFFFF"
                font.pixelSize: 16
                font.bold: true
            }

            Text {
                text: "Current path: " + (appController.editorPresenter.projectPath.length > 0
                                          ? appController.editorPresenter.projectPath
                                          : "No active project")
                color: "#E5E7EB"
                wrapMode: Text.WordWrap
                Layout.fillWidth: true
            }

            ProjectActionButton {
                text: "Change Project Path"
                fillColor: "#EAB308"
                actionEnabled: appController.editorPresenter.projectPath.length > 0
                Layout.fillWidth: true
                onClicked: projectPathDialog.open()
            }

            Text {
                text: "Project weight: Not available yet"
                color: "#D1D5DB"
                font.pixelSize: 14
                Layout.fillWidth: true
            }

            ProjectActionButton {
                text: "Delete Project"
                fillColor: "#DC2626"
                actionEnabled: appController.editorPresenter.projectPath.length > 0
                Layout.fillWidth: true
                onClicked: {
                    var path = appController.editorPresenter.projectPath
                    if (path.length === 0) {
                        return
                    }
                    if (appController.projectManagerPresenter.deleteProject(path)) {
                        projectSettingsWindow.close()
                        appController.router.goToProjectManager()
                    }
                }
            }

            Item { Layout.fillHeight: true }

            ProjectActionButton {
                text: "Close"
                fillColor: "#4B5563"
                Layout.fillWidth: true
                onClicked: projectSettingsWindow.close()
            }
        }
    }
    Window {
        id: generalSettingsWindow
        title: "General settings"
        transientParent: root
        modality: Qt.ApplicationModal
        flags: Qt.Dialog
        color: "#1F1F1F"
        width: 460
        height: 420
        visible: false

        component SettingsActionButton: Item {
            id: settingsButtonRoot
            property string text: ""
            property color fillColor: "#EAB308"
            signal clicked()
            implicitWidth: label.implicitWidth + 36 + 4
            implicitHeight: label.implicitHeight + 24 + 4

            Rectangle {
                anchors.fill: parent
                color: settingsButtonRoot.fillColor
                border.color: "#000000"
                border.width: 2
                antialiasing: false

                Rectangle {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.leftMargin: 2
                    anchors.rightMargin: 2
                    anchors.top: parent.top
                    anchors.topMargin: 2
                    height: 2
                    color: "#FFFFFF"
                    opacity: 0.22
                    antialiasing: false
                }

                Rectangle {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.leftMargin: 2
                    anchors.rightMargin: 2
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: 2
                    height: 2
                    color: "#000000"
                    opacity: 0.20
                    antialiasing: false
                }
            }

            Text {
                id: label
                anchors.centerIn: parent
                text: settingsButtonRoot.text
                color: "#FFFFFF"
                font.pixelSize: 14
                font.bold: true
            }

            MouseArea {
                anchors.fill: parent
                onClicked: settingsButtonRoot.clicked()
            }
        }

        component SettingsCheckBox: CheckBox {
            id: settingsCheckBoxRoot
            indicator: Rectangle {
                x: 0
                y: Math.round((settingsCheckBoxRoot.height - height) / 2) + 2
                implicitWidth: 16
                implicitHeight: 16
                radius: 2
                border.color: "#FFFFFF"
                border.width: 1
                color: settingsCheckBoxRoot.checked ? "#16A34A" : "transparent"

                Rectangle {
                    width: 3
                    height: 7
                    radius: 1
                    color: "#FFFFFF"
                    visible: settingsCheckBoxRoot.checked
                    x: 5
                    y: 6
                    rotation: -45
                    antialiasing: false
                }

                Rectangle {
                    width: 3
                    height: 11
                    radius: 1
                    color: "#FFFFFF"
                    visible: settingsCheckBoxRoot.checked
                    x: 10
                    y: 2
                    rotation: 45
                    antialiasing: false
                }
            }
            contentItem: Text {
                text: settingsCheckBoxRoot.text
                color: "#FFFFFF"
                font.pixelSize: 14
                verticalAlignment: Text.AlignVCenter
                leftPadding: settingsCheckBoxRoot.indicator.width + settingsCheckBoxRoot.spacing
            }
        }

        Shortcut {
            sequence: "Esc"
            context: Qt.WindowShortcut
            onActivated: generalSettingsWindow.close()
        }

        Rectangle {
            anchors.fill: parent
            color: "transparent"
            border.color: "#353535"
            border.width: 1
        }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 16
            spacing: 12

            Text {
                text: "Interface"
                color: "#FFFFFF"
                font.pixelSize: 16
                font.bold: true
            }

            SettingsCheckBox {
                text: "Show 3D button"
                checked: root.show3DButton
                onToggled: root.show3DButton = checked
            }

            SettingsCheckBox {
                text: "Show overlay button"
                checked: root.showOverlayButton
                onToggled: root.showOverlayButton = checked
            }

            SettingsCheckBox {
                text: "Show scale labels"
                checked: root.showScaleLabels
                onToggled: root.showScaleLabels = checked
            }

            SettingsCheckBox {
                text: "Show coordinate label"
                checked: root.showCoordinateLabel
                onToggled: root.showCoordinateLabel = checked
            }

            Item { Layout.fillHeight: true }

            SettingsActionButton {
                Layout.alignment: Qt.AlignLeft
                text: "Donate"
                onClicked: Qt.openUrlExternally("https://www.donationalerts.com/r/clotm")
            }

            SettingsActionButton {
                text: "Close"
                fillColor: "#DC2626"
                Layout.fillWidth: true
                onClicked: generalSettingsWindow.close()
            }
        }
    }

    Window {
        id: newProjectWindow
        title: "New Project"
        transientParent: root
        modality: Qt.ApplicationModal
        flags: Qt.Dialog
        color: "#111827"
        width: Math.min(root.width - 80, 760)
        height: Math.min(root.height - 80, 700)
        visible: false

        onClosing: function(close) {
            if (appController.router.currentView === 1) {
                appController.router.goToProjectManager()
            }
            close.accepted = true
        }

        Shortcut {
            sequence: "Esc"
            context: Qt.WindowShortcut
            onActivated: newProjectWindow.close()
        }

        NewProjectView {
            anchors.fill: parent
            onBackRequested: {
                appController.router.goToProjectManager()
                newProjectWindow.hide()
            }
            onChooseImportFileRequested: newProjectImportDialog.open()
            onCreateRequested: {
                if (appController.createProjectAndOpenEditor()) {
                    newProjectWindow.hide()
                }
            }
        }
    }

    StackLayout {
        anchors.fill: parent
        currentIndex: appController.router.currentView === 2 ? 1 : 0

        ProjectManagerView {
            onCreateRequested: appController.startNewProject()
            onImportRequested: importDialog.open()
            onTutorialRequested: tutorialDialog.open()
            onOpenRequested: function(path) { appController.openRecentProject(path) }
        }

        EditorView {
            showViewportModeToggleButton: root.show3DButton
            showOverlayToggleButton: root.showOverlayButton
            showScaleLabel: root.showScaleLabels
            showCoordinateLabel: root.showCoordinateLabel
            onBackRequested: openProjectManagerWithSave()
            onSaveRequested: {
                if (appController.editorPresenter.projectPath.length > 0) {
                    appController.editorPresenter.saveProject("", appController.editorPresenter.projectName)
                } else {
                    saveDialog.open()
                }
            }
            onExportRequested: exportDialog.open()
            onImportRequested: importDialog.open()
        }
    }

    Connections {
        target: appController.router
        function onCurrentViewChanged() {
            if (appController.router.currentView === 1) {
                if (!newProjectWindow.visible) {
                    newProjectWindow.show()
                }
                newProjectWindow.requestActivate()
            } else if (newProjectWindow.visible) {
                newProjectWindow.hide()
            }
        }
    }

    ValidationErrorDialog {
        id: errorDialog
        message: appController.editorPresenter.lastError
    }
    RecoveryDialog {
        id: recoveryDialog
        onRestoreRequested: {
            if (appController.editorPresenter.tryRecoverAutosave()) {
                appController.router.goToEditor()
            }
        }
        onDiscardRequested: appController.editorPresenter.clearAutosaveSnapshot()
    }

    Connections {
        target: appController.editorPresenter
        function onLastErrorChanged() {
            if (appController.editorPresenter.lastError.length > 0) {
                errorDialog.open()
            }
        }
    }

    Component.onCompleted: {
        if (appController.editorPresenter.hasAutosaveSnapshot()) {
            recoveryDialog.open()
        }
    }

    Shortcut { sequence: "Ctrl+N"; onActivated: appController.startNewProject() }
    Shortcut { sequence: "Ctrl+O"; onActivated: openImportDialog.open() }
    Shortcut {
        sequence: "Ctrl+S"
        onActivated: {
            if (appController.editorPresenter.projectPath.length > 0) {
                appController.editorPresenter.saveProject("", appController.editorPresenter.projectName)
            } else {
                saveDialog.open()
            }
        }
    }
    Shortcut { sequence: "Ctrl+Shift+S"; onActivated: exportDialog.open() }
    Shortcut { sequence: "Ctrl+Shift+E"; onActivated: exportDialog.open() }
    Shortcut { sequence: "Ctrl+Z"; onActivated: appController.editorPresenter.undo() }
    Shortcut { sequence: "Ctrl+Y"; onActivated: appController.editorPresenter.redo() }
    Shortcut { sequence: "B"; onActivated: appController.editorPresenter.setTool("Brush") }
    Shortcut { sequence: "E"; onActivated: appController.editorPresenter.setTool("Eraser") }
    Shortcut { sequence: "I"; onActivated: appController.editorPresenter.setTool("Eyedropper") }
    Shortcut { sequence: "F"; onActivated: appController.editorPresenter.setTool("Fill") }
    Shortcut { sequence: "A"; onActivated: appController.editorPresenter.setTool("Selection") }
    Shortcut { sequence: "V"; onActivated: appController.editorPresenter.setTool("Move") }
    Shortcut {
        sequence: "M"
        onActivated: appController.editorPresenter.setMirrorEnabled(!appController.editorPresenter.mirrorEnabled)
    }
}
