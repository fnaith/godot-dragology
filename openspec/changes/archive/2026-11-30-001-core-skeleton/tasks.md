# Tasks: Core Skeleton (001-core-skeleton)

**Related**: proposal.md, design.md, specs/  
**Status**: In progress (P0-P1 complete, P2/P3/P4/P5 partially complete)  
**Last synced**: 2026-11-29

> Scope note: Original proposal scoped P0+P1 only. Implementation has progressed into P2-P5; this task file tracks actual delivered work and remaining gaps. Proposal/design scope text may need a separate reconciliation if desired.

---

## Phase 0: Foundation (Core Types & Base Classes) — Done

- [x] **T0.1**: Create `addons/dragology/plugin.cfg` with name/version/author/script
- [x] **T0.2**: Create `addons/dragology/plugin.gd` (EditorPlugin stub)
- [x] **T0.3**: Create `addons/dragology/elements/drag_element.gd` — base class with id, parent, children, transform, stacking_path, props, protocol methods, pool support
- [x] **T0.4**: Create `addons/dragology/elements/drag_element_protocol.gd` — protocol interface documentation + CustomElementWrapper
- [x] **T0.5**: Create core type files: `drag_frame.gd`, `drag_result.gd`, `drag_init_context.gd`
- [x] **T0.6**: Create operator hierarchy: `operator.gd`, `modifier.gd`, `primitive.gd`
- [x] **T0.7**: Create `specs/drag_spec.gd` — DragSpec AST with Type enum, fields, modifier chain methods
- [x] **T0.8**: Create `specs/drag_spec_builder.gd` — d.* static API (fixed, vary, closest, between, drop_target, switch_to_state_and_follow)
- [x] **T0.9**: Create `specs/drag_spec_to_behavior.gd` — compiler (initial stub later wired; compile path implemented)
- [x] **Verify**: Plugin/project loads headless without errors (`python harness/run.py` includes load/smoke coverage)

## Phase 1: Built-in Elements — Done

- [x] **T1.1**: Create `elements/builtin/rect_element.gd`
- [x] **T1.2**: Create `elements/builtin/circle_element.gd`
- [x] **T1.3**: Create `elements/builtin/line_element.gd`
- [x] **T1.4**: Create `elements/builtin/polygon_element.gd`
- [x] **T1.5**: Create `elements/builtin/path_element.gd` (M L H V Z baseline)
- [x] **T1.6**: Create `elements/builtin/text_element.gd`
- [x] **T1.7**: Create `elements/builtin/group_element.gd`
- [x] **T1.8**: Create `elements/builtin/image_element.gd`
- [x] **T1.9**: Create `elements/builtin/builtin_factory.gd` — factory function `create_element(type, id, props)`
- [x] **Verify**: Built-in elements instantiate/protocol/bounds covered by passing test suites

## Phase 2: Renderer Pipeline — Mostly Done

- [x] **T2.1**: Create `renderer/speculative_renderer.gd` — `layer_elements()`, `_extract_id_nodes()`, transform accumulation, descendent tracking, stacking path computation
- [x] **T2.2**: Object pool support for speculative rendering/elements (acquire/release/reset paths present)
- [x] **T2.3**: Create `renderer/interpolation_engine.gd` — `lerp_element()`, value/transform interpolation, fade support
- [x] **T2.4**: Layered interpolation (`lerp_layered`, weighted paths as needed by behavior)
- [x] **T2.5**: Create `renderer/sync_layer.gd` — sync/create/update/remove/reorder, node pool
- [x] **T2.6**: Built-in Node mapping/rendering (Circle stroke/opacity, centered text box, line/polygon/rect/image/group/path handling; PathElement M/L/H/V/Z baseline)
- [x] **T2.7**: Stacking path comparison + absolute z-index handling; sibling-index stacking fix; clamp z_index to CANVAS_ITEM_Z_MAX
- [x] **T2.8**: Emerge/fade behavior polish (bidirectional augment in lerp_layered, fade typed-opacity sync, synthetic emerge clone/scale fallback; interpolation tests 14→22)
- [x] **T2.9**: SyncLayer node reuse/props diff optimization (equality guards on hot props, reorder skip when index unchanged)
- [x] **Verify**: Render/layer/interpolate/sync exercised by P0+P1/interpolation/examples smoke suites

## Phase 3: Transform System — Mostly Done

- [x] **T3.1**: Transform parse/serialize/combine utilities implemented
- [x] **T3.2**: Transform lerp / shortest-path angle handling
- [x] **T3.3**: Local/global transform helpers; global transform updates in ops/interpolation paths
- [x] **T3.4**: Transform serialization edge cases audited/fixed (serialize T*R*S order, rotate-around-point composition, near-zero noise, singular global_to_local; transform tests 13→24)
- [x] **Verify**: Transform tests pass (13/13)

## Phase 4: Optimization (P4) — Partial

- [x] **T4.1**: Add `math/distance_minimizer.gd` with warm-start and per-param scaling
- [x] **T4.2**: Implement penalty-based Nelder-Mead / COBYLAOptimizer path (passes ported tests)
- [x] **T4.3**: Integrate VaryOp with DistanceMinimizer; anchor_pos grab point semantics; 360° winding normalization
- [x] **T4.4**: Port upstream optimization tests
- [x] **T4.5**: Full COBYLA linear-approximation parity ??ported Powell COBYLA (JSXGraph/jcobyla) to GDScript (`cobyla_optimizer.gd`: _cobylb/_trstlp/_find_minimum, con>=0 convention, good_enough early exit); DistanceMinimizer passes split constraints to COBYLA; all 13/13 optimization tests pass, full harness green.
- [x] **T4.6**: Profile/caching for Vary/Closest-heavy drags ??profiled timeline/three-way/slider/rotary; optimized DistanceMinimizer (good-enough early exit, stability, no explored allocs, constraint-aware fast path) and ClosestOp (staggered periodic eval + lower-bound branch skipping). Timeline drag avg 20.0ms??.4ms, p95 21.3ms??.1ms (60-frame headless profile).
- [x] **Verify**: Optimization tests pass (13/13)

## Phase 5: Operators & Spec Compile (P3 delivered) — Done

- [x] **T5.1**: Implement 15 operators + operator base classes
- [x] **T5.2**: Implement `DragSpecToBehavior.compile()`; accepts raw state dict as `fixed()`; draggable call convention `draggable.call(state, dragged_id)`
- [x] **T5.3**: BetweenOp Delaunay convex-hull projection weights; 2-point rubberband overshoot; unlayer/rebuild; grab_pos from interpolated preview
- [x] **T5.4**: ClosestOp lockPast; DragResult.grab_pos; Paths support
- [x] **T5.5**: WithBranchTransitionOp blends preview/grab_pos during branch switches
- [x] **Verify**: Paths/P2/operator-related suites pass (paths 25/25, P2 21/21)

## Phase 6: Acceptance Examples (P5 delivered) — Done (visual parity accepted)

- [x] **T6.1**: `switch` example
- [x] **T6.2**: `three_way_switch` example
- [x] **T6.3**: `reorderable_list` example
- [x] **T6.4**: `slider` example
- [x] **T6.5**: `rotary_dial` example
- [x] **T6.6**: `timeline` example
- [x] **T6.7**: `DragController` input/lifecycle, 150ms cubic drop transition
- [x] **T6.8**: Parity fixes (anchor_pos/grab_pos, stacking, id-based child pairing, readout placement, winding, z_index clamp)
- [x] **Verify**: `python harness/run.py` examples pass (6/6); user visual parity acceptance completed 2026-11-29

## Phase 7: Test Porting & Harness — Mostly Done

- [x] **T7.1**: P0+P1 tests (13/13)
- [x] **T7.2**: Optimization tests (13/13)
- [x] **T7.3**: Transform tests (13/13)
- [x] **T7.4**: Interpolation tests (14/14)
- [x] **T7.5**: Paths tests (25/25)
- [x] **T7.6**: P2 feasible grabPos/lockPast/withOverlay tests (21/21)
- [x] **T7.7**: Harness runs all suites via `python harness/run.py`
- [x] **T7.8**: Port more feasible upstream tests (grabPos sharpness/natural-neighbor/changeResult-wrapper, bounds/layers adaptations) — done: grabPos rendered-preview match for fixed/between/closest/withSnapRadius/between(sharpness)/between(natural-neighbor) (upstream grabPos.test.tsx feasible subset); BetweenOp sharpness + natural-neighbor interpolation supported; ChangeResultOp/spec.change_result supported (grabPos dropped on preview replace, preserved when explicit); natural-neighbor 10/10. Bounds/layers feasible subset ported/adapted (svgx/bounds.test.tsx + svgx/layers.test.tsx) 58/58. Full upstream 32-file inventory classified in `docs/upstream-test-parity.md`; `math/delaunay.test.ts` adapted as `tests/test_delaunay.gd` (11/11); `userOps.test.tsx` adapted as `tests/test_user_ops.gd` (6/6) with custom op/modifier + active-path composition support; `svgx/path.test.tsx` and `svgx/index.test.tsx` feasible ID/path/find/accumulated-transform subsets adapted as `tests/test_path_semantics.gd` (19/19). Feasible core parity targets from inventory exhausted (remaining items Not portable / Out of scope / Needs feature).
- [x] **T7.9**: Decide/document Godot-protocol equivalents for non-portable SVG/React upstream tests — `docs/upstream-test-parity.md` classifies all 32 upstream tests (Ported/Adapted/Feasible/Needs feature/Not portable/Out of scope) with Godot equivalents and gaps.

## Phase 8: Visual Regression / CI Polish — Pending

- [x] **T8.1**: Run visual regression capture (screenshots + odiff baselines for 6 examples x 3 states: idle/drag_mid/drag_end) ??`harness/capture_visual.gd` captures via Godot renderer; `harness/visual.py` + odiff 4.5.0 baselines in `harness/visual/baseline/` (18 PNGs).
- [x] **T8.2**: Add/update baseline artifact workflow ??`harness/capture_visual.gd` (capture) + `harness/visual.py` (odiff compare/create baseline); `harness/visual/current/` and `diff/` gitignored. Beckett addon still gitignored in worktree (copied locally for editor use).

## Phase 9: OpenSpec / Bookkeeping — In Progress

- [x] **T9.1**: Sync `tasks.md` with actual delivered work (this update)
- [x] **T9.2**: Reconcile `proposal.md`/`design.md` scope text to reflect actual P0-P5 delivery and remaining gaps
- [x] **T9.3**: Decide handling for change-level `specs/**/*.md` artifact — **decision (2026-11-29, Option A)**: keep change open; intentionally omit change-level delta specs because canonical specs already live in `openspec/specs/` (11 files). `openspec status` will continue to show specs artifact incomplete; this is accepted bookkeeping debt until archive/restructure.
- [x] **T9.4**: Closeout summary (2026-11-30) ??harness green (P0+P1 13, optimization 13, transform 24, interpolation 22, paths 25, P2 48, natural-neighbor 10, bounds/layers 58, delaunay 11, user-ops 6, path-semantics 19, examples 6). Implemented: core skeleton, transform/paths/interpolation, P2 elements/render/sync/stacking/overlay, P3 ops, P4 COBYLA+DistanceMinimizer (T4.5 parity port), P5 6 examples, feasible upstream parity/adaptations, T4.6 perf, T8 visual baselines. Follow-ups: bounds-based emerge interpolation parity, PathElement curves/arcs beyond M/L/H/V/Z, Control first-class wrapper strategy, Cassini oval todo upstream, change-level delta-spec bookkeeping (Option A accepted).

---

## Verification Evidence (current)

- `python harness/run.py` → PASS all suites (P0+P1 13, optimization 13, transform 24, interpolation 22, paths 25, P2 48, natural-neighbor 10, examples 6)
- User visual parity acceptance against upstream demos: completed (2026-11-29)
- Visual regression baselines: 18 odiff baselines (6 examples x idle/drag_mid/drag_end) in `harness/visual/baseline/`
- Known deviations: COBYLA full linear approximation not implemented
