# Proposal: Core Skeleton (001-core-skeleton)

**Status**: In Progress (P0-P1 complete; P2-P5 partially delivered)  
**Related ADR**: 0001 (rendering model: single custom node element model with component protocol)  
**Related Specs**: `drag_element.md`, `builtin_elements.md`, `drag_spec.md`, `speculative_renderer.md`, `interpolation_engine.md`, `sync_layer.md`, `cobyla_optimizer.md`, `primitives.md`, `modifiers.md`, `combinators.md`, `acceptance_examples.md`

---

## Why

ADR-0001 defines the Godot port architecture. This change established the foundational skeleton and has since expanded into operator compilation, optimization, tests, and acceptance examples needed for practical parity validation.

## What

### Delivered

1. **Element/protocol/core types**: `DragElement`, protocol/custom wrapper, built-in elements (Rect/Circle/Line/Polygon/Path/Text/Group/Image), core frame/result/init context types.
2. **Spec system**: `DragSpec`, `DragSpecBuilder` (`d.*`), `DragSpecToBehavior.compile()`; raw state dict as `fixed()`; draggable call convention `draggable.call(state, dragged_id)`.
3. **Renderer pipeline**: `SpeculativeRenderer`, `InterpolationEngine`, `SyncLayer`, transform utils; id-based child pairing, stacking-path sibling index, z_index clamp, drop/branch transitions.
4. **Operators**: 15 operators + base classes; BetweenOp Delaunay projection/rubberband; ClosestOp lockPast; WithBranchTransitionOp blend; VaryOp winding normalization.
5. **Optimization**: `DistanceMinimizer` + penalty-based Nelder-Mead `COBYLAOptimizer` path (warm-start, per-param scaling).
6. **Tests/examples**: `python harness/run.py` passes all suites (P0+P1 13, optimization 13, transform 24, interpolation 22, paths 25, P2 48, natural-neighbor 10, examples 6). Six acceptance examples load and user visual parity acceptance completed 2026-11-29.

### Remaining / Out of Scope

- Full COBYLA linear-approximation parity (current optimizer passes ported tests).
- Beckett visual regression baselines/odiff in main repo (Beckett unavailable in this worktree).
- P2 polish: emerge/fade parity, SyncLayer node reuse/props diff, transform serialization edge cases.
- Performance profiling/caching for timeline/three-way micro-stutter.
- More upstream test ports and Godot-protocol equivalents for non-portable SVG/React tests.
- Godot-specific extensions (physics, 3D, multiplayer), fuzz/bench/CI expansion.
- OpenSpec bookkeeping: change-level delta specs intentionally omitted for `001-core-skeleton`; canonical specs live in `openspec/specs/`. Revisit before archive.

## Success Criteria

- [x] Plugin/project loads headless without errors (covered by harness/smoke).
- [x] 8 built-in elements implemented with protocol.
- [x] `layer_elements()` flattens ID'd trees; stacking/order fixes applied.
- [x] Interpolation handles transforms/colors/numbers/fade paths used by current suites.
- [x] `SyncLayer.sync()` creates/updates/removes/reorders SceneTree nodes.
- [x] Object pooling used in element/render paths.
- [x] Optimization converges for ported tests (13/13).
- [x] 6 acceptance examples pass harness and user visual parity check.
- [ ] Full COBYLA parity and Beckett visual regression baselines.
