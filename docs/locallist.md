# Layer System Redesign Checklist

## 1. Scope and Success Criteria
- [ ] Define target behavior: each UI layer is a real pixel layer with independent content, visibility, opacity, and order.
- [ ] Define compatibility: existing projects without layer stacks still open correctly.
- [ ] Define MVP done criteria: reordering must change overlap result, per-layer visibility works independently, save/autosave restores exact layer stack.

## 2. Domain Model Changes
- [x] Add a `ProjectLayer` domain model (id, name, kind/base-overlay-both, visible, opacity, locked, texture buffer).
- [x] Add `LayerStack` container to `SkinProject` (ordered list of `ProjectLayer`, selected layer id/index).
- [x] Keep old `SkinProject.texture` only as optional flattened cache or remove if no longer needed.
- [x] Add utility for layer compositing (alpha blend in stack order).

## 3. Presenter / Editor State Changes
- [x] Remove assumptions that only two paint targets exist (`Base`/`Overlay`) for custom layers.
- [ ] Replace `activeLayer` string API with selected layer id/index API.
- [ ] Add presenter API for full layer operations:
- [ ] `addLayer`, `duplicateLayer`, `deleteLayer`, `renameLayer`, `moveLayer`.
- [ ] `setLayerVisible`, `setLayerOpacity`, `selectLayer`.
- [x] Ensure painting tools write only to selected layer buffer.
- [x] Keep optional “paint to both base+overlay” as explicit mode, not implicit metadata hack.

## 4. Rendering Pipeline
- [x] Build a compositor that flattens layer textures in strict list order.
- [x] Ensure “topmost list item = topmost render layer” (or explicitly define opposite and keep consistent).
- [x] Apply per-layer visibility and opacity during compositing.
- [ ] Rework preview update path to avoid full PNG/base64 regeneration on each micro-change if possible.
- [ ] Keep 2D and 3D preview sourcing from same composited output.

## 5. Tool Semantics
- [x] Brush/Eraser/Fill/Replace apply to selected layer only.
- [x] Eyedropper reads composited result (or selected layer only, if explicitly chosen in settings).
- [x] Mirror logic operates on selected layer writes.
- [x] Selection/Move operations affect selected layer pixels unless multi-layer mode is explicitly enabled.

## 6. History / Undo-Redo
- [x] Refactor history commands to store layer-aware diffs (layer id + before/after region).
- [ ] Ensure undo/redo restores both pixel data and layer metadata changes (move, rename, opacity, visibility).

## 7. Save / Load Format
- [x] Extend `project.json` schema with layer stack metadata.
- [x] Choose layer texture storage strategy:
- [x] Single folder with `layers/<layer-id>.png` files.
- [x] Include schema version in metadata.
- [x] Save and load selected layer, order, visibility, opacity, lock state, kind.
- [x] Preserve backward compatibility for old projects (`skin.png` + legacy metadata).

## 8. Autosave / Recovery
- [x] Autosave all layer textures + metadata (same structure as normal save, reduced frequency/size).
- [x] Recovery path restores exact layer stack state.
- [x] Keep fallback recovery for old autosave snapshots.

## 9. UI Integration
- [ ] Bind Layers panel to presenter-backed layer model (no local-only source of truth).
- [ ] Ensure drag-reorder updates true layer order in presenter.
- [ ] Ensure layer visibility toggles affect only targeted layer.
- [ ] Ensure opacity slider updates selected layer only.
- [ ] Ensure rename text field layout is stable and clipped.

## 10. Migration Plan
- [ ] Implement loader migration for legacy projects:
- [ ] Create default stack from legacy texture (Base + Overlay or Base-only depending on format).
- [ ] Convert legacy per-project layer JSON fields if present.
- [ ] Write migrated format on next save.

## 11. Performance Optimizations
- [ ] Batch layer property updates into one presenter/compositor call.
- [x] Throttle high-frequency slider updates.
- [ ] Cache composited image and update only dirty regions when possible.
- [ ] Avoid unnecessary QML model rebuilds on every incremental change.

## 12. Test Plan
- [ ] Unit tests: compositing order, opacity math, visibility masking.
- [ ] Unit tests: load/save round-trip with multiple layers.
- [ ] Unit tests: autosave/recovery round-trip with multiple layers.
- [ ] Integration tests: draw on lower+upper, swap, verify overlap changes.
- [ ] Integration tests: hide/show single layer and verify isolated effect.
- [ ] Integration tests: undo/redo for pixel edits + reorder + opacity.

## 13. Rollout / Safety
- [x] Add project schema version constant and validation.
- [x] Add explicit error messages for missing/corrupt layer files.
- [ ] Keep temporary compatibility path until migration is proven stable.
- [ ] Remove obsolete Base/Overlay-only hacks after parity is confirmed.
