# SkinLab Planned Working File System

## 1. Purpose

This document defines the planned production file system for the project **"The perfect skin editor for minecraft"** and maps each file to concrete functionality.

It is aligned with:
- `docs/deep-research-report.md`
- `docs/MVP.md`

This file is implementation-focused: it shows where code lives, what each file does, and how the user flow is represented in the project.

---

## 2. User Flow (Top-Level Product Workflow)

The application startup flow is fixed and must be represented directly in the filesystem and routing:

1. **Project Manager (first screen)**
- First screen shown to the user.
- Shows recent projects list.
- Shows 3D previews/thumbnails for each recent project skin.
- Offers "Open Project", "Create New Project", and "Tutorial".

2. **New Project Window**
- Opens from Project Manager.
- Contains project settings (name, model type, format, optional template).
- Shows 3D previews of template skins.
- On confirm, creates project and transitions to editor.

3. **Editor Window**
- Full skin editor environment.
- Includes all MVP features from `docs/MVP.md`: tools, layers, 2D+3D sync, history, autosave, validation, export.

---

## 3. Planned Repository Layout

```text
SkinLab/
  CMakeLists.txt
  main.cpp

  src/
    app/
      AppBootstrap.h
      AppBootstrap.cpp
      AppRouter.h
      AppRouter.cpp
      AppController.h
      AppController.cpp
      ProjectSession.h
      ProjectSession.cpp

    domain/
      SkinProject.h
      SkinProject.cpp
      SkinModelType.h
      SkinFormat.h
      SkinTexture.h
      SkinTexture.cpp
      SkinPart.h
      LayerType.h
      PixelColor.h
      PixelPoint.h
      PixelRect.h
      ValidationResult.h
      ValidationService.h
      ValidationService.cpp
      MirrorMap.h
      MirrorMap.cpp
      FillToolOp.h
      FillToolOp.cpp
      ReplaceColorOp.h
      ReplaceColorOp.cpp
      BrushOp.h
      BrushOp.cpp
      EraseOp.h
      EraseOp.cpp

    services/
      ProjectRepository.h
      ProjectRepository.cpp
      AutosaveService.h
      AutosaveService.cpp
      ExportService.h
      ExportService.cpp
      ImportService.h
      ImportService.cpp
      ThumbnailService.h
      ThumbnailService.cpp
      PreviewRenderService.h
      PreviewRenderService.cpp
      TutorialService.h
      TutorialService.cpp

    history/
      EditCommand.h
      HistoryStack.h
      HistoryStack.cpp
      BrushCommand.h
      BrushCommand.cpp
      FillCommand.h
      FillCommand.cpp
      ReplaceColorCommand.h
      ReplaceColorCommand.cpp
      EraseCommand.h
      EraseCommand.cpp

    editor/
      EditorState.h
      EditorState.cpp
      ToolState.h
      ToolState.cpp
      SelectionState.h
      SelectionState.cpp
      LayerState.h
      LayerState.cpp
      PartVisibilityState.h
      PartVisibilityState.cpp

    presenters/
      ProjectManagerPresenter.h
      ProjectManagerPresenter.cpp
      NewProjectPresenter.h
      NewProjectPresenter.cpp
      EditorPresenter.h
      EditorPresenter.cpp

  qml/
    Main.qml

    views/
      ProjectManagerView.qml
      NewProjectView.qml
      EditorView.qml

    panels/
      RecentProjectsPanel.qml
      TutorialPanel.qml
      NewProjectSettingsPanel.qml
      TemplatePreviewPanel.qml
      ToolsPanel.qml
      LayersPanel.qml
      PartsPanel.qml
      ColorPanel.qml
      PosePanel.qml
      ExportPanel.qml

    canvas/
      Canvas2DView.qml
      Preview3DView.qml
      UVGuideOverlay.qml

    dialogs/
      ImportDialog.qml
      ValidationErrorDialog.qml
      RecoveryDialog.qml
      ExportDialog.qml

    components/
      AppHeader.qml
      PrimaryButton.qml
      SecondaryButton.qml
      IconButton.qml
      ToggleChip.qml
      NumberField.qml
      ColorSwatch.qml
      ProjectCard.qml
      TemplateCard.qml
      EmptyState.qml

  assets/
    templates/
      steve_default.png
      alex_default.png
      blank_64x64.png
      blank_64x32.png
    uv/
      steve_uv_64x64.png
      alex_uv_64x64.png
      legacy_uv_64x32.png
    icons/
      app/
      tools/
      parts/
    tutorial/
      intro_step_01.png
      intro_step_02.png
      intro_step_03.png

  data/
    examples/
      sample_project_01/
      sample_project_02/

  tests/
    domain/
      test_validation_service.cpp
      test_fill_tool_op.cpp
      test_replace_color_op.cpp
      test_mirror_map.cpp
    services/
      test_import_service.cpp
      test_export_service.cpp
      test_autosave_service.cpp
      test_thumbnail_service.cpp
    history/
      test_history_stack.cpp

  docs/
    deep-research-report.md
    MVP.md
    filesystem.md
    checklist.md
```

---

## 4. File-by-File Responsibilities

## 4.1 Root Files

- `CMakeLists.txt`
  - Declares the Qt targets.
  - Registers QML modules.
  - Adds source groups for app/domain/services/editor/history/presenters.
  - Wires test targets.

- `main.cpp`
  - Application entry point.
  - Bootstraps Qt runtime and QML engine.
  - Creates `AppBootstrap` and initializes routing.

---

## 4.2 App Layer (`src/app`)

- `AppBootstrap.h/.cpp`
  - Startup orchestration.
  - Initializes services, repositories, presenters.
  - Ensures Project Manager is first route.

- `AppRouter.h/.cpp`
  - Route transitions:
    - Project Manager -> New Project
    - Project Manager -> Editor (open existing)
    - New Project -> Editor
    - Project Manager -> Tutorial

- `AppController.h/.cpp`
  - Global app actions: shutdown, recovery checks, unsaved changes logic.

- `ProjectSession.h/.cpp`
  - Runtime state for the currently opened project.
  - Holds links to editor state, history, and persistence services.

---

## 4.3 Domain Layer (`src/domain`) - Header Files Are Core Contracts

- `SkinProject.h/.cpp`
  - Main domain aggregate: project metadata + texture + settings.

- `SkinModelType.h`
  - Enum for `Steve`/`Alex` model styles.

- `SkinFormat.h`
  - Enum and helpers for `64x64` and `64x32` compatibility.

- `SkinTexture.h/.cpp`
  - RGBA pixel buffer and safe pixel access methods.

- `SkinPart.h`
  - Enum for logical body parts (head, torso, arms, legs).

- `LayerType.h`
  - Enum for `Base` and `Overlay`.

- `PixelColor.h`, `PixelPoint.h`, `PixelRect.h`
  - Value objects for pixel operations.

- `ValidationResult.h`
  - Structured validation output with codes and user-readable messages.

- `ValidationService.h/.cpp`
  - Validates imports, model/format rules, export safety.

- `MirrorMap.h/.cpp`
  - Maps pixel coordinates between mirrored body regions.

- `FillToolOp.h/.cpp`
  - Flood fill and replace-all fill behavior with tolerance/scope modes.

- `ReplaceColorOp.h/.cpp`
  - Color replacement operation with threshold handling.

- `BrushOp.h/.cpp`
  - Brush stroke operation logic.

- `EraseOp.h/.cpp`
  - Erasing operation with alpha handling.

---

## 4.4 Services (`src/services`)

- `ProjectRepository.h/.cpp`
  - Read/write project files and metadata.
  - Load recent projects index used by Project Manager.

- `AutosaveService.h/.cpp`
  - Timed snapshot writes.
  - Recovery metadata and restore path.

- `ExportService.h/.cpp`
  - Final PNG export and pre-export validation.

- `ImportService.h/.cpp`
  - PNG import, parsing, and initial conversion checks.

- `ThumbnailService.h/.cpp`
  - Builds and caches thumbnails/previews for recent projects.

- `PreviewRenderService.h/.cpp`
  - Produces 3D preview images for Project Manager cards and template cards.

- `TutorialService.h/.cpp`
  - Tutorial step content and progression state.

---

## 4.5 History (`src/history`)

- `EditCommand.h`
  - Base interface for reversible operations.

- `HistoryStack.h/.cpp`
  - Undo/redo stack and command execution lifecycle.

- `BrushCommand.h/.cpp`, `FillCommand.h/.cpp`, `ReplaceColorCommand.h/.cpp`, `EraseCommand.h/.cpp`
  - Per-tool reversible command implementations.

---

## 4.6 Editor State (`src/editor`)

- `EditorState.h/.cpp`
  - Central editor runtime state.

- `ToolState.h/.cpp`
  - Active tool, brush size, tolerance, mirror state.

- `SelectionState.h/.cpp`
  - Selection and targeting context.

- `LayerState.h/.cpp`
  - Active layer and layer visibility.

- `PartVisibilityState.h/.cpp`
  - Per-body-part visibility and isolation state.

---

## 4.7 Presenters (`src/presenters`)

- `ProjectManagerPresenter.h/.cpp`
  - Provides recent projects and tutorial actions to `ProjectManagerView.qml`.
  - Exposes 3D preview thumbnails for each recent project entry.

- `NewProjectPresenter.h/.cpp`
  - Manages settings form values and template preview selection.
  - Produces initial `SkinProject` on confirmation.

- `EditorPresenter.h/.cpp`
  - Binds editor UI actions to domain operations and services.

---

## 4.8 QML Screens (`qml/views`) - Mandatory User Journey

- `ProjectManagerView.qml` (first screen)
  - Entry screen shown at startup.
  - Shows list/grid of recent projects.
  - Each project card includes a 3D preview render.
  - Contains tutorial entry button and open/create actions.

- `NewProjectView.qml`
  - Project creation form.
  - Settings include project name, skin format, model type, and template choice.
  - Shows live/static 3D previews of template skins.

- `EditorView.qml`
  - Main editor screen with complete MVP functionality.
  - Hosts tool panels, layer controls, part controls, color controls, 2D canvas, and 3D preview.

---

## 4.9 QML Panels and Components

- `qml/panels/RecentProjectsPanel.qml`
  - Recent projects with preview thumbnails and metadata.

- `qml/panels/TutorialPanel.qml`
  - Tutorial launch and progress controls.

- `qml/panels/NewProjectSettingsPanel.qml`
  - New project options and validation feedback.

- `qml/panels/TemplatePreviewPanel.qml`
  - Template cards with 3D visual preview and selection.

- `qml/panels/ToolsPanel.qml`
  - Brush/eraser/fill/replace/eyedropper and tool params.

- `qml/panels/LayersPanel.qml`
  - Base/overlay switching and visibility toggles.

- `qml/panels/PartsPanel.qml`
  - Per-part visibility/isolation controls.

- `qml/panels/ColorPanel.qml`
  - Color picker and swatches.

- `qml/panels/PosePanel.qml`
  - 3D preview pose presets.

- `qml/panels/ExportPanel.qml`
  - Export options and status.

- `qml/canvas/Canvas2DView.qml`
  - Pixel layout editing with zoom/pan/guides.

- `qml/canvas/Preview3DView.qml`
  - 3D skin model rendering and rotation.

- `qml/canvas/UVGuideOverlay.qml`
  - UV boundaries and helper overlays.

- `qml/dialogs/*.qml`
  - Import, validation errors, recovery, export dialogs.

- `qml/components/*.qml`
  - Reusable UI primitives used by all screens.

---

## 5. Planned Functional Coverage by Screen

## 5.1 Project Manager

Planned functionality:
- show latest/recent projects;
- show 3D preview for each project;
- open selected project;
- create new project;
- open tutorial;
- show empty-state guidance when no projects exist.

## 5.2 New Project Window

Planned functionality:
- set project name;
- choose format (`64x64` / `64x32`);
- choose model (`Steve` / `Alex`);
- choose template skin;
- inspect template using 3D preview;
- validate settings before create;
- create project and open editor.

## 5.3 Editor Window

Planned functionality (MVP-complete set):
- 2D/3D synchronized editing;
- brush, eraser, fill, eyedropper, replace color, mirror;
- base/overlay layer controls;
- part visibility and isolation;
- undo/redo;
- autosave + crash recovery;
- import/export validation;
- final PNG export.

---

## 6. Header File Policy

Header files (`*.h`) define the architecture contracts and must remain stable and intentional.

Rules:
- Every module has explicit `*.h` interface and `*.cpp` implementation.
- Domain header files avoid Qt UI dependencies.
- Presenter and service headers expose only required public APIs.
- Cross-module references should prefer forward declarations when possible.
- New features must start by extending/adding the correct header interface before implementation.

---

## 7. Build and Evolution Notes

- The current codebase is minimal (`main.cpp`, `Main.qml`, `CMakeLists.txt`) and will be expanded to this layout incrementally.
- Initial milestones should implement in this order:
  1. app/domain/service headers + core project manager screen;
  2. new project flow + template previews;
  3. editor core tools and history;
  4. autosave/recovery and export hardening;
  5. full tests and documentation sync.

This structure keeps code navigable and ensures the required user flow is first-class in both architecture and UI.
