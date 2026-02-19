cmake_minimum_required(VERSION 3.16)

project(SkinLab VERSION 0.1 LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

find_package(Qt6 REQUIRED COMPONENTS Quick QuickControls2 Quick3D Network)

qt_standard_project_setup(REQUIRES 6.8)

set(SKINLAB_SOURCES
    main.cpp
    src/app/AppBootstrap.cpp
    src/app/AppController.cpp
    src/app/AppRouter.cpp
    src/app/ProjectSession.cpp
    src/domain/BrushOp.cpp
    src/domain/EraseOp.cpp
    src/domain/FillToolOp.cpp
    src/domain/MirrorMap.cpp
    src/domain/ReplaceColorOp.cpp
    src/domain/SkinProject.cpp
    src/domain/SkinTexture.cpp
    src/domain/ValidationService.cpp
    src/editor/EditorState.cpp
    src/editor/LayerState.cpp
    src/editor/PartVisibilityState.cpp
    src/editor/SelectionState.cpp
    src/editor/ToolState.cpp
    src/history/BrushCommand.cpp
    src/history/EditCommand.cpp
    src/history/EraseCommand.cpp
    src/history/FillCommand.cpp
    src/history/HistoryStack.cpp
    src/history/ReplaceColorCommand.cpp
    src/presenters/EditorPresenter.cpp
    src/presenters/NewProjectPresenter.cpp
    src/presenters/ProjectManagerPresenter.cpp
    src/services/AutosaveService.cpp
    src/services/ExportService.cpp
    src/services/ImportService.cpp
    src/services/NicknameImportService.cpp
    src/services/PreviewRenderService.cpp
    src/services/ProjectRepository.cpp
    src/services/ThumbnailService.cpp
    src/services/TutorialService.cpp
)

qt_add_executable(appSkinLab
    ${SKINLAB_SOURCES}
)

qt_add_qml_module(appSkinLab
    URI SkinLab
    VERSION 1.0
    QML_FILES
        qml/Main.qml
        qml/views/ProjectManagerView.qml
        qml/views/NewProjectView.qml
        qml/views/EditorView.qml
        qml/panels/RecentProjectsPanel.qml
        qml/panels/TutorialPanel.qml
        qml/panels/NewProjectSettingsPanel.qml
        qml/panels/TemplatePreviewPanel.qml
        qml/panels/ToolsPanel.qml
        qml/panels/LayersPanel.qml
        qml/panels/PartsPanel.qml
        qml/panels/ColorPanel.qml
        qml/panels/PosePanel.qml
        qml/panels/ExportPanel.qml
        qml/canvas/Canvas2DView.qml
        qml/canvas/Preview3DView.qml
        qml/canvas/UVGuideOverlay.qml
        qml/dialogs/ImportDialog.qml
        qml/dialogs/ValidationErrorDialog.qml
        qml/dialogs/RecoveryDialog.qml
        qml/dialogs/ExportDialog.qml
        qml/dialogs/SaveProjectDialog.qml
        qml/components/AppHeader.qml
        qml/components/PrimaryButton.qml
        qml/components/SecondaryButton.qml
        qml/components/IconButton.qml
        qml/components/ToggleChip.qml
        qml/components/NumberField.qml
        qml/components/ColorSwatch.qml
        qml/components/ProjectCard.qml
        qml/components/TemplateCard.qml
        qml/components/EmptyState.qml
        qml/components/SkinPreview3D.qml
    RESOURCES
        assets/icons/tools/fi-sr-pencil.svg
        assets/icons/tools/eraser-fill.svg
        assets/icons/tools/fi-rr-fill.svg
        assets/icons/tools/fi-sr-fill.svg
        assets/icons/tools/fi-rr-eye-dropper.svg
        assets/icons/tools/symmetry-vertical.svg
        assets/icons/tools/bounding-box.svg
        assets/icons/tools/arrows-move.svg
        assets/icons/app/fi-rs-copy-alt.svg
        assets/icons/app/Logo.svg
        assets/models/rig.glb
        assets/uv/def.png
)

set_target_properties(appSkinLab PROPERTIES
    MACOSX_BUNDLE_BUNDLE_VERSION ${PROJECT_VERSION}
    MACOSX_BUNDLE_SHORT_VERSION_STRING ${PROJECT_VERSION_MAJOR}.${PROJECT_VERSION_MINOR}
    MACOSX_BUNDLE TRUE
    WIN32_EXECUTABLE TRUE
)

target_link_libraries(appSkinLab
    PRIVATE Qt6::Quick Qt6::QuickControls2 Qt6::Quick3D Qt6::Network
)

include(GNUInstallDirs)
install(TARGETS appSkinLab
    BUNDLE DESTINATION .
    LIBRARY DESTINATION ${CMAKE_INSTALL_LIBDIR}
    RUNTIME DESTINATION ${CMAKE_INSTALL_BINDIR}
)
