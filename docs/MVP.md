# MVP Technical Documentation: The Perfect Skin Editor for Minecraft

## 1. Document Purpose

This document defines the MVP (Minimum Viable Product) for the project **"The perfect skin editor for minecraft"** and translates the findings from `docs/deep-research-report.md` into an implementation-oriented plan.

The goal is to ship a working editor that is:
- fast for beginners;
- precise enough for experienced skin artists;
- technically robust for long-term expansion.

This specification is intentionally detailed so it can be used by engineering, design, and QA without additional interpretation.

---

## 2. Product Definition

### 2.1 Product Goal

Build a desktop-first skin editor that makes creating, previewing, and exporting Minecraft skins significantly easier than current mainstream options, while preserving strict compatibility with Java and Bedrock skin workflows.

### 2.2 Core Problem

Existing editors typically force tradeoffs:
- beginner-friendly but limited tooling;
- advanced tooling but weak UX consistency;
- strong browser/mobile presence but poor precision for repeated professional use.

MVP resolves this by combining:
- a clean workflow (new/import/edit/preview/export);
- essential high-value art tools;
- predictable file compatibility and export guarantees.

### 2.3 Target Users

- **Beginner creators**: first custom skin, need simple and safe workflow.
- **Intermediate creators**: repeated edits, need speed tools and better preview.
- **Advanced pixel artists**: rely on precision operations (selection, replace, symmetry, shading assistance).

---

## 3. MVP Scope

### 3.1 In Scope (Must Have)

1. Skin formats:
- Java-compatible PNG skin support: `64x64` and legacy `64x32`.
- Model type support: `Steve` (classic arms) and `Alex` (slim arms).

2. Editing modes:
- 2D texture layout editing.
- 3D model painting/preview synchronized with 2D texture.

3. Core tools:
- Pencil/Brush.
- Eraser.
- Fill bucket (contiguous and non-contiguous modes).
- Eyedropper.
- Replace color (threshold/tolerance).
- Mirror painting (left/right limb symmetry shortcuts).

4. Layer behavior:
- Base layer editing.
- Overlay layer editing.
- Toggle visibility per layer and per body region.

5. UX essentials:
- Undo/redo history.
- Autosave (local draft).
- Manual save/open.
- Import from local PNG and export to PNG.

6. Preview:
- 3D rotation.
- Pose presets (at least Idle, Walk-style, T-pose).
- Basic light/environment presets.

7. Reliability:
- Strict validation of dimensions and alpha behavior.
- Crash-safe local session recovery.

### 3.2 Out of Scope (Post-MVP)

- Real-time collaborative editing.
- Plugin marketplace.
- Full resource-pack authoring pipeline.
- Animation timeline authoring.
- In-app community publishing/gallery backend.
- Mobile-native clients.

---

## 4. Competitive Insights Incorporated (from Deep Research)

The MVP intentionally borrows high-value patterns from leading tools analyzed in `docs/deep-research-report.md`:

- From PMCSkin3D-style workflows:
  - robust 3D-first painting plus practical pixel tools;
  - replacement and threshold-based operations.

- From NeedCoolerShoes-style workflows:
  - layer-first thinking;
  - useful artist accelerators (shade-related behavior, mirror logic, wrap-aware fills).

- From SkinMC/NovaSkin strengths:
  - frictionless import/export and strong preview states.

- From professional pipelines (Blockbench + pixel editors):
  - deterministic PNG compatibility;
  - explicit separation between artist editing workflow and final packaging/export workflow.

This MVP does not attempt to match every advanced feature from every competitor. It focuses on the minimum set with the highest impact on daily skin production speed and quality.

---

## 5. Functional Requirements

### 5.1 Project Creation & Import

- User can create a blank project with:
  - resolution: `64x64` or `64x32`;
  - model: `Steve` or `Alex`.
- User can import existing PNG and system validates:
  - dimensions;
  - channel format;
  - compatibility constraints.
- Invalid inputs show clear errors and no destructive partial load.

### 5.2 Canvas and View Modes

- 2D mode:
  - full texture map visible;
  - zoom + pan;
  - optional UV guides.
- 3D mode:
  - rotatable model;
  - paint directly on mesh;
  - part visibility filters.
- 2D and 3D edits are immediately synchronized.

### 5.3 Tooling Requirements

- Brush/pencil size control.
- Eraser with hard alpha clear.
- Fill modes:
  - contiguous region fill;
  - replace all matching color in target scope.
- Eyedropper reads exact RGBA.
- Replace-color supports tolerance parameter.
- Mirror mode options:
  - global horizontal mirror;
  - limb-pair mirror mapping.

### 5.4 Layer and Part Controls

- Active edit target: `Base` or `Overlay`.
- Visibility toggles:
  - base on/off;
  - overlay on/off;
  - per-part visibility (head, torso, right/left arms, right/left legs).
- Optional isolation mode for active part.

### 5.5 History and Persistence

- Undo/redo at stroke granularity.
- Autosave snapshots on interval (default 30 seconds).
- Recovery flow on app restart after unclean shutdown.
- Explicit file save/open operations.

### 5.6 Export Requirements

- Java output: valid skin PNG.
- Optional Bedrock-ready metadata helper in post-MVP (documented, not implemented in MVP).
- Export validator ensures final file meets dimension and format rules.

---

## 6. Non-Functional Requirements

### 6.1 Performance

- Brush latency target: near-real-time under normal desktop hardware.
- Preview interaction remains smooth at normal zoom and default skin size.

### 6.2 Stability

- No data loss for normal edit sessions.
- Recovery path must restore most recent autosave snapshot.

### 6.3 Usability

- Core edit loop (new/import -> edit -> preview -> export) must be discoverable without tutorial.
- Keyboard shortcuts for frequent actions (undo, redo, save, layer switch, tool switch).

### 6.4 Compatibility

- Output files load correctly in Minecraft skin workflows expecting `64x64`/`64x32` PNG.

---

## 7. Technical Architecture (MVP)

### 7.1 Current Stack

The current repository is a Qt Quick application:
- C++ entry point initializes Qt app and QML engine.
- QML defines UI root window.
- CMake builds and packages a single executable with a QML module.

### 7.2 Architecture Direction

MVP architecture should follow a clean split:

1. **UI Layer (QML)**
- Views, toolbars, panels, canvas interactions.
- Minimal business logic.

2. **Application Layer (C++ QObject services)**
- Tool state orchestration.
- Undo/redo command stack.
- File import/export and autosave orchestration.

3. **Domain Layer (pure logic)**
- Skin model structures.
- Pixel operations (fill, replace, mirror).
- Validation rules.

4. **Infrastructure Layer**
- Local filesystem persistence.
- Config and autosave storage.

This structure keeps rendering/UI concerns independent from core skin manipulation logic.

---

## 8. Project File System (Current + MVP Target)

### 8.1 Current Repository Layout

Current files observed in the project:

```text
SkinLab/
  CMakeLists.txt
  main.cpp
  Main.qml
  docs/
    deep-research-report.md
    checklist.md
    MVP.md
```

Current implementation state:
- `main.cpp` boots `QGuiApplication` and loads QML module `SkinLab/Main`.
- `Main.qml` currently contains a minimal window placeholder.
- `CMakeLists.txt` defines Qt6 Quick app target `appSkinLab`.

### 8.2 Target MVP File System Layout

Recommended near-term structure (incremental migration):

```text
SkinLab/
  CMakeLists.txt
  main.cpp

  src/
    app/
      AppController.h/.cpp
      ProjectSession.h/.cpp
    domain/
      SkinModel.h/.cpp
      SkinFormat.h/.cpp
      PixelOps.h/.cpp
      MirrorMap.h/.cpp
      Validation.h/.cpp
    services/
      FileService.h/.cpp
      AutosaveService.h/.cpp
      ExportService.h/.cpp
      HistoryService.h/.cpp

  qml/
    Main.qml
    views/
      EditorShell.qml
      Canvas2DView.qml
      Preview3DView.qml
      Toolbar.qml
      LayerPanel.qml
      PartsPanel.qml
      ColorPanel.qml
      StatusBar.qml
    components/
      IconButton.qml
      ToolButton.qml
      NumericInput.qml

  assets/
    uv/
      steve_64x64.png
      alex_64x64.png
      legacy_64x32.png
    icons/

  tests/
    domain/
      test_validation.cpp
      test_fill.cpp
      test_replace.cpp
      test_mirror.cpp
    services/
      test_export.cpp
      test_autosave.cpp

  docs/
    deep-research-report.md
    MVP.md
    checklist.md
```

Notes:
- `src/domain` remains UI-agnostic and unit-testable.
- `qml/views` holds screen-level components.
- `qml/components` holds reusable primitives.
- `assets/uv` contains reference guides.
- `tests/` enforces behavior for critical pixel operations.

---

## 9. Product Workflow (User Workflow)

### 9.1 Primary Editing Workflow

1. Start app.
2. Choose `New Skin` or `Import Skin`.
3. Select model type (`Steve`/`Alex`) and format (`64x64`/`64x32`) when needed.
4. Enter editing shell with:
- tool selection;
- color controls;
- layer/part controls;
- 2D and 3D view.
5. Iterate paint -> preview -> adjust.
6. Save project state locally (optional).
7. Export final PNG.

### 9.2 Autosave and Recovery Workflow

1. App autosaves draft state on interval and on key transitions.
2. If unexpected exit occurs, launch screen detects recoverable session.
3. User chooses `Restore` or `Discard`.
4. Restored project opens with preserved undo context if available.

### 9.3 Validation Workflow

- Validation runs:
  - on import;
  - on export;
  - when switching incompatible model/format options.
- Errors are explicit and actionable:
  - incorrect dimensions;
  - unsupported format;
  - alpha/channel edge-case issues.

---

## 10. Engineering Workflow (Development Workflow)

### 10.1 Branching and Delivery

Recommended lightweight workflow:

1. `main` remains releasable.
2. Short-lived feature branches per module (`feature/editor-tools`, `feature/autosave`, etc.).
3. Pull request with:
- code;
- tests;
- docs update when behavior changes.
4. Merge only after CI passes and core manual test checklist passes.

### 10.2 Development Sequence (Implementation Order)

Suggested build order for MVP:

1. Data model and validation layer.
2. File import/export.
3. 2D canvas tool pipeline.
4. Undo/redo command model.
5. 3D synchronized preview.
6. Layer/part visibility controls.
7. Autosave/recovery.
8. Polish + QA hardening.

This order reduces integration risk by securing core correctness before UI complexity.

### 10.3 Testing Workflow

- Unit tests for domain logic first.
- Integration tests for file and autosave services.
- Manual exploratory testing for UI interactions.
- Regression suite focused on:
  - fill behavior;
  - replace tolerance;
  - mirror mapping;
  - export validity.

### 10.4 Release Workflow (MVP)

1. Tag candidate build.
2. Run full regression checklist.
3. Produce packaged desktop binary.
4. Publish release notes with known limitations.

---

## 11. Data Model (MVP)

### 11.1 Core Entities

- `SkinProject`
  - project id;
  - created/updated timestamps;
  - model type;
  - texture dimensions;
  - active layer;
  - file path (optional).

- `SkinTexture`
  - RGBA pixel buffer;
  - width/height;
  - dirty state.

- `EditOperation`
  - operation type (brush/fill/replace/etc.);
  - target region;
  - before/after diff data;
  - timestamp.

- `HistoryStack`
  - undo stack;
  - redo stack;
  - cap limits.

### 11.2 Persistent Artifacts

- Manual project save file (if implemented in MVP, optional custom format).
- Autosave snapshot file(s).
- Final PNG export file.

---

## 12. UI/UX Specification (MVP)

### 12.1 Editor Shell Layout

- Top bar: file actions + project metadata.
- Left panel: tool list and tool parameters.
- Center: switchable 2D/3D main workspace.
- Right panel: layers, parts, poses, lighting.
- Bottom status bar: zoom, cursor pixel, active color, model type.

### 12.2 Default Shortcuts

- `Ctrl+N`: new project
- `Ctrl+O`: open/import
- `Ctrl+S`: save
- `Ctrl+Shift+S`: export
- `Ctrl+Z`: undo
- `Ctrl+Y`: redo
- `B`: brush
- `E`: eraser
- `I`: eyedropper
- `F`: fill
- `M`: mirror toggle

### 12.3 Error UX

- Non-blocking warnings for recoverable issues.
- Blocking modal for export/import failures with exact cause and remediation.

---

## 13. Risks and Mitigations

1. **Risk**: Complex synchronization between 2D and 3D editing.
- Mitigation: Single source texture buffer + deterministic projection mapping tests.

2. **Risk**: Fill/replace edge cases produce unexpected edits.
- Mitigation: unit tests for tolerance thresholds and region boundaries.

3. **Risk**: Autosave corruption or stale recovery state.
- Mitigation: atomic write strategy + snapshot versioning + startup integrity check.

4. **Risk**: Scope creep from advanced tooling requests.
- Mitigation: strict MVP gate and backlog triage by user impact.

---

## 14. Definition of Done (MVP)

MVP is complete when all conditions are true:

1. A user can create/import a valid skin, edit it in 2D and 3D, and export a valid PNG.
2. Base/overlay and body-part visibility controls work as documented.
3. Core tools (brush, eraser, fill, eyedropper, replace, mirror) are implemented and tested.
4. Undo/redo and autosave recovery are functional.
5. Critical domain operations have automated tests.
6. Documentation reflects real behavior and known limitations.

---

## 15. Post-MVP Roadmap (High-Level)

1. Advanced selection tools (lasso, polygon, flood select with preview).
2. Palette workflows (import/export palette libraries).
3. Texture filters and shading assistance modes.
4. Bedrock skin-pack helper generation (`manifest.json`, `skins.json`, localization stubs).
5. Optional cloud sync and publishing integrations.
6. Plugin or scripting interface for power users.

---

## 16. Traceability to Research Report

This MVP specification is derived from `docs/deep-research-report.md`, especially these themes:
- support for standard Minecraft skin dimensions and model variants;
- practical value of 2D+3D synchronized workflows;
- strong demand for replace/fill/mirror and layer-aware editing;
- importance of reliable export compatibility;
- separation between quick-creation UX and professional-grade precision features.

The implementation intentionally starts with stable core editing and compatibility guarantees, then expands toward advanced/professional features in post-MVP phases.
