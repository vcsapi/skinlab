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
    property bool pendingProjectManagerNavigation: false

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
                onTriggered: projectSettingsDialog.open()
            }
            Action {
                text: "General settings"
                onTriggered: generalSettingsDialog.open()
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
            }
        }
    }
    Dialog {
        id: projectSettingsDialog
        title: "Project Settings"
        modal: true
        width: 420
        standardButtons: Dialog.Ok
        contentItem: Text {
            color: "#111827"
            text: "Project settings UI is a placeholder for now."
            wrapMode: Text.WordWrap
            width: 360
        }
    }
    Dialog {
        id: generalSettingsDialog
        title: "General settings"
        modal: true
        width: 420
        standardButtons: Dialog.Ok
        contentItem: Text {
            color: "#111827"
            text: "General settings UI is a placeholder for now."
            wrapMode: Text.WordWrap
            width: 360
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

        NewProjectView {
            anchors.fill: parent
            onBackRequested: {
                appController.router.goToProjectManager()
                newProjectWindow.hide()
            }
            onCreateRequested: {
                appController.createProjectAndOpenEditor()
                newProjectWindow.hide()
            }
        }
    }

    StackLayout {
        anchors.fill: parent
        currentIndex: appController.router.currentView === 2 ? 1 : 0

        ProjectManagerView {
            onCreateRequested: appController.startNewProject()
            onImportRequested: importDialog.open()
            onOpenRequested: function(path) { appController.openRecentProject(path) }
        }

        EditorView {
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
