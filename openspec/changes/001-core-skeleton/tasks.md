# Tasks: Core Skeleton (P0+P1)

**Related**: proposal.md, design.md, specs/

---

## Phase 0: Foundation (Core Types & Base Classes)

- [ ] **T0.1**: Create `addons/dragology/plugin.cfg` with name/version/author/script
- [ ] **T0.2**: Create `addons/dragology/plugin.gd` (EditorPlugin stub)
- [ ] **T0.3**: Create `addons/dragology/elements/drag_element.gd` — base class with id, parent, children, transform, stacking_path, props, protocol methods, pool support
- [ ] **T0.4**: Create `addons/dragology/elements/drag_element_protocol.gd` — protocol interface documentation + CustomElementWrapper
- [ ] **T0.5**: Create core type files: `drag_frame.gd`, `drag_result.gd`, `drag_init_context.gd`
- [ ] **T0.6**: Create operator hierarchy: `operator.gd`, `modifier.gd`, `primitive.gd`
- [ ] **T0.7**: Create `specs/drag_spec.gd` — DragSpec AST with Type enum, fields, modifier chain methods
- [ ] **T0.8**: Create `specs/drag_spec_builder.gd` — d.* static API (fixed, vary, closest, between, drop_target, switch_to_state_and_follow)
- [ ] **T0.9**: Create `specs/drag_spec_to_behavior.gd` — compiler stub (returns null for now, wired in P3)
- [ ] **Verify**: `godot --headless --path . --editor --quit` loads without errors

## Phase 1: Built-in Elements

- [ ] **T1.1**: Create `elements/builtin/rect_element.gd`
- [ ] **T1.2**: Create `elements/builtin/circle_element.gd`
- [ ] **T1.3**: Create `elements/builtin/line_element.gd`
- [ ] **T1.4**: Create `elements/builtin/polygon_element.gd`
- [ ] **T1.5**: Create `elements/builtin/path_element.gd` (Phase 1: M L H V Z only)
- [ ] **T1.6**: Create `elements/builtin/text_element.gd`
- [ ] **T1.7**: Create `elements/builtin/group_element.gd`
- [ ] **T1.8**: Create `elements/builtin/image_element.gd`
- [ ] **T1.9**: Create `elements/builtin/builtin_factory.gd` — factory function `create_element(type, id, props)`
- [ ] **Verify**: All 8 elements instantiate, implement protocol, bounds correct

## Phase 2: Renderer Pipeline

- [ ] **T2.1**: Create `renderer/speculative_renderer.gd` — `layer_elements()`, `_extract_id_nodes()`, transform accumulation, descendent tracking, stacking path computation
- [ ] **T2.2**: Create `renderer/speculative_renderer.gd` pool — `_acquire()`, `_release()`, `_reset_for_pool()`
- [ ] **T2.3**: Create `renderer/interpolation_engine.gd` — `lerp_element()`, `_lerp_value()`, `_lerp_transform()`, `fade_element()`, `augment_with_emerging()`
- [ ] **T2.4**: Create `renderer/interpolation_engine.gd` — `lerp_layered()`, `lerp_layered_weighted()`
- [ ] **T2.5**: Create `renderer/sync_layer.gd` — `sync()`, `_create_node()`, `_update_node()`, `_remove_node()`, `_reorder_nodes()`, node pool
- [ ] **T2.6**: Create `renderer/sync_layer.gd` — built-in Node mapping (Rect→ColorRect, Circle→Polygon2D, etc.)
- [ ] **T2.7**: Create `renderer/sync_layer.gd` — stacking path comparison, absolute z-index handling
- [ ] **Verify**: render → layer → interpolate → sync pipeline works end-to-end with 2 elements

## Phase 3: Transform System

- [ ] **T3.1**: Create `renderer/transform_utils.gd` — `parse_transform()`, `serialize_transform()`, `combine_transforms()`
- [ ] **T3.2**: Create `renderer/transform_utils.gd` — `lerp_transform()`, `_lerp_angle()` (shortest path)
- [ ] **T3.3**: Create `renderer/transform_utils.gd` — `local_to_global()`, `global_to_local()`
- [ ] **Verify**: Round-trip parse→serialize→parse produces identical transform

## Phase 4: COBYLA Optimizer

- [ ] **T4.1**: Create `math/cobyla_optimizer.gd` — COBYLA algorithm port (simplex, trust region, constraints)
- [ ] **T4.2**: Create `math/cobyla_optimizer.gd` — constraint helpers (in_order, less_than, more_than, equal, and)
- [ ] **T4.3**: Create `math/cobyla_optimizer.gd` — param path resolution (resolve_param, set_param)
- [ ] **Verify**: Simple quadratic minimization converges; constraint satisfaction verified

## Phase 5: Tests

- [ ] **T5.1**: Create `tests/unit/test_drag_element.gd` — element identity, hierarchy, transform, protocol
- [ ] **T5.2**: Create `tests/unit/test_builtin_elements.gd` — bounds, props, interpolation for all 8
- [ ] **T5.3**: Create `tests/unit/test_speculative_renderer.gd` — layering, descendent tracking, pool
- [ ] **T5.4**: Create `tests/unit/test_interpolation_engine.gd` — lerp values, transforms, colors, fade, weighted
- [ ] **T5.5**: Create `tests/unit/test_sync_layer.gd` — create, update, remove, reorder nodes
- [ ] **T5.6**: Create `tests/unit/test_transform_utils.gd` — parse, serialize, lerp, round-trip
- [ ] **T5.7**: Create `tests/unit/test_cobyla_optimizer.gd` — convergence, constraints
- [ ] **T5.8**: Create `tests/acceptance_runner.gd` — orchestrates all tests
- [ ] **Verify**: All unit tests pass headless

## Phase 6: Integration & Cleanup

- [ ] **T6.1**: Wire `drag_spec_to_behavior.gd` stub (returns null, full implementation in P3)
- [ ] **T6.2**: Create placeholder `examples/` directory with README
- [ ] **T6.3**: Run full headless test suite
- [ ] **T6.4**: Run Beckett screenshot regression (baseline)
- [ ] **T6.5**: Commit and push

---

## Verification Plan

1. **Headless plugin load**: `godot --headless --path . --editor --quit` → no errors
2. **Unit tests**: `godot --headless --path . -s tests/acceptance_runner.gd` → all pass
3. **Integration**: Render 2-element tree → layer → interpolate → sync → verify SceneTree has 2 nodes
4. **COBYLA**: Simple quadratic converges in <100 iterations
5. **Performance baseline**: 100-element tree init <500ms, frame <16ms