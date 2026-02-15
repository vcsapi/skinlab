# MVP Creation Checklist: The Perfect Skin Editor for Minecraft

This checklist is derived from `docs/MVP.md` and is intended for day-to-day implementation tracking.

## 1. Project Setup and Architecture

- [x] Confirm baseline build works from current root (`CMakeLists.txt`, `main.cpp`, `Main.qml`).
- [x] Create and wire target source folders:
  - [x] `src/app`
  - [x] `src/domain`
  - [x] `src/services`
  - [x] `src/history`
  - [x] `src/editor`
  - [x] `src/presenters`
  - [x] `qml/views`, `qml/panels`, `qml/canvas`, `qml/dialogs`, `qml/components`
- [x] Register new C++ sources and QML files in `CMakeLists.txt`.
- [x] Keep UI logic inside QML/presenters and business logic in C++ domain/services.
- [x] Ensure all domain modules are UI-agnostic and testable.

Acceptance criteria:
- [x] App launches successfully after architecture split.
- [x] No circular dependencies between UI and domain layers.
- [x] New files compile cleanly.

## 2. Core Domain Model

- [x] Implement core project entity (`SkinProject`) with metadata and texture state.
- [ ] Implement format/model enums and helpers:
  - [x] `64x64`
  - [x] `64x32`
  - [x] `Steve`
  - [x] `Alex`
- [x] Implement texture buffer abstraction with safe RGBA reads/writes.
- [x] Implement part/layer enums for head/torso/arms/legs and base/overlay.
- [x] Implement validation result model with user-facing errors.

Acceptance criteria:
- [ ] Domain objects can be created without UI.
- [ ] Invalid configuration produces structured validation errors.
- [ ] Model and format data are serializable for services.

## 3. Project Creation and Import

- [x] Implement new project flow:
  - [x] choose project name
  - [x] choose format (`64x64` / `64x32`)
  - [x] choose model (`Steve` / `Alex`)
- [x] Implement PNG import service.
- [x] Validate import dimensions and compatibility before load.
- [x] Add blocking error dialog for invalid imports.
- [x] Ensure failed import never mutates current project state.

Acceptance criteria:
- [ ] User can create blank valid project in both formats.
- [ ] User can import valid PNG successfully.
- [ ] Invalid PNGs are rejected with clear reason.

## 4. Editor Shell and Navigation

- [x] Build editor shell layout:
  - [x] top bar
  - [x] tools panel
  - [x] layer/parts panel
  - [x] color panel
  - [x] 2D canvas + 3D preview
  - [x] status bar
- [x] Implement navigation into editor from startup flow.
- [x] Display active model type and format in editor UI.

Acceptance criteria:
- [ ] Editor opens with all primary controls visible.
- [ ] Layout works at standard desktop resolution.
- [ ] No blocking UI errors on first project open.

## 5. 2D and 3D View Synchronization

- [x] Implement 2D texture view with zoom and pan.
- [x] Implement optional UV guide overlay.
- [x] Implement interactive 3D preview (rotate model).
- [x] Implement paint-on-3D projection.
- [x] Ensure immediate sync both directions (2D edits appear in 3D and vice versa).
- [x] Add part visibility filters in 3D view.

Acceptance criteria:
- [ ] Pixel changes in either mode are instantly reflected in the other mode.
- [ ] 3D navigation remains smooth during normal use.
- [x] UV guides can be toggled without data change.

## 6. Core Editing Tools

- [x] Implement brush/pencil with adjustable size.
- [x] Implement eraser with hard alpha clear behavior.
- [x] Implement fill tool modes:
  - [x] contiguous fill
  - [x] replace all matching color in scope
- [x] Implement eyedropper that reads exact RGBA.
- [x] Implement replace-color with tolerance threshold.
- [x] Implement selection tool for selecting texture areas.
- [x] Implement move tool for repositioning selected texture areas.
- [x] Implement mirror painting:
  - [x] global horizontal mirror
  - [x] limb-pair mirror mapping

Acceptance criteria:
- [ ] Each tool produces deterministic result on repeated input.
- [ ] Replace-color tolerance is user-adjustable and observable.
- [ ] Mirror mode correctly maps left/right paired parts.

## 7. Layer and Part Controls

- [x] Implement active edit target switch (`Base` / `Overlay`).
- [x] Implement base layer visibility toggle.
- [x] Implement overlay visibility toggle.
- [x] Implement per-body-part visibility toggles.
- [x] Implement optional part isolation mode.

Acceptance criteria:
- [ ] Editing applies only to selected active layer.
- [ ] Hiding layers/parts affects preview, not underlying data.
- [ ] Isolation mode limits interaction to selected part.

## 8. History and Persistence

- [x] Implement command-based undo/redo stack.
- [x] Track history at stroke granularity.
- [x] Implement manual save/open project operations.
- [x] Implement autosave every 30 seconds (configurable later).
- [x] Persist autosave snapshots safely (atomic writes).
- [x] Detect unclean shutdown and present recovery prompt on launch.

Acceptance criteria:
- [ ] Undo/redo works across all core tools.
- [ ] Autosave snapshots are created without UI freeze.
- [ ] Recovery restores latest valid snapshot.

## 9. Export and Compatibility

- [x] Implement export to Java-compatible PNG.
- [x] Run validation before export.
- [x] Block export if output is invalid.
- [x] Preserve correct dimensions and alpha channel in exported image.
- [x] Add user feedback for successful export path/file.

Acceptance criteria:
- [ ] Exported files are valid `64x64` or `64x32` PNG.
- [ ] Exported skins load in expected Minecraft skin workflows.
- [ ] Invalid export attempts return actionable messages.

## 10. Performance and Stability Requirements

- [ ] Profile brush latency under normal editing usage.
- [ ] Optimize bottlenecks in paint and synchronization path.
- [ ] Verify smooth 3D interaction at default zoom/scene settings.
- [ ] Validate no data loss across long editing sessions.
- [ ] Validate crash-safe behavior for autosave/recovery path.

Acceptance criteria:
- [ ] Brush interaction is near-real-time on target hardware.
- [ ] No reproducible data-loss scenarios in test sessions.
- [ ] Recovery path consistently offers latest autosave.

## 11. Usability and Shortcuts

- [x] Implement keyboard shortcuts:
  - [x] `Ctrl+N` new project
  - [x] `Ctrl+O` open/import
  - [x] `Ctrl+S` save
  - [x] `Ctrl+Shift+S` export
  - [x] `Ctrl+Z` undo
  - [x] `Ctrl+Y` redo
  - [x] `B` brush
  - [x] `E` eraser
  - [x] `I` eyedropper
  - [x] `F` fill
  - [x] `A` selection
  - [x] `V` move
  - [x] `M` mirror toggle
- [ ] Ensure core loop is discoverable without tutorial.
- [ ] Add clear in-app validation and error messages.

Acceptance criteria:
- [ ] Shortcuts trigger correct action from editor context.
- [ ] First-time user can complete new/import -> edit -> export flow.
- [ ] Error dialogs are specific and non-ambiguous.

## 12. Testing

- [ ] Add domain unit tests:
  - [ ] validation
  - [ ] fill behavior
  - [ ] replace-color behavior
  - [ ] mirror mapping
- [ ] Add service tests:
  - [ ] import
  - [ ] export
  - [ ] autosave/recovery
- [ ] Add history tests for undo/redo command stack.
- [ ] Create manual regression checklist for UI flows.

Acceptance criteria:
- [ ] Critical domain tests pass.
- [ ] Service tests pass for normal and edge cases.
- [ ] Manual regression checklist passes before release candidate.

## 13. Documentation and Release Readiness

- [ ] Keep `docs/MVP.md` in sync with actual implementation.
- [ ] Keep `docs/filesystem.md` in sync with implemented structure.
- [ ] Document known limitations and out-of-scope features.
- [ ] Prepare release notes and MVP scope statement.
- [ ] Tag release candidate and run final checklist pass.

Acceptance criteria:
- [ ] Docs match shipped behavior.
- [ ] All must-have MVP requirements from `docs/MVP.md` are complete.
- [ ] Release candidate is buildable, testable, and reproducible.

## 14. Final Definition of Done (Global Gate)

- [ ] User can create/import skin, edit in synchronized 2D/3D, and export valid PNG.
- [ ] Core tools are implemented and tested (brush, eraser, fill, eyedropper, replace, mirror).
- [ ] Layer and part controls function correctly.
- [ ] Undo/redo and autosave recovery are reliable.
- [ ] Validation guards import/export paths.
- [ ] Documentation reflects final MVP behavior and constraints.
