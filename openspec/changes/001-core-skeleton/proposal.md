# Proposal: Core Skeleton (P0+P1)

**Status**: Proposed  
**Related ADR**: 0001 (rendering model: single custom node element model with component protocol)  
**Related Specs**: `drag_element.md`, `builtin_elements.md`, `drag_spec.md`, `speculative_renderer.md`, `interpolation_engine.md`, `sync_layer.md`, `cobyla_optimizer.md`

---

## Why

The ADR-0001 has been accepted and specifies a complete architecture for porting Dragology to Godot. We need to build the foundational skeleton — `DragElement` base class, component protocol, built-in elements, spec system, renderer pipeline, and sync layer — before any operator or example can be implemented.

## What

Build the P0 (core skeleton) + P1 (built-in elements) phases:

1. **Element system**: `DragElement` base class + component protocol (`_dragology_get_interpolatable_props`, `_dragology_get_bounds`, `_dragology_interpolate_props`) + `CustomElementWrapper`
2. **8 built-in elements**: Rect, Circle, Line, Polygon, Path, Text, Group, Image
3. **Spec system**: `DragSpec` AST, `DragSpecBuilder` (d.* API), `DragSpecToBehavior` compiler, operator base classes
4. **Renderer pipeline**: `SpeculativeRenderer` (layer_elements, render_states, object pool), `InterpolationEngine` (lerp_element, lerp_layered, lerp_layered_weighted, fade_element, augment_with_emerging), `SyncLayer` (sync, create/update/remove/reorder nodes)
5. **Transform system**: parse, serialize, lerp, combine transforms (port from upstream transform.ts)
6. **COBYLA optimizer**: Port from upstream cobyla.js (needed by VaryOp in P3)

## Out of Scope

- Operators (primitives, combinators, modifiers) — P3
- Acceptance examples (6 study examples) — P3
- Performance optimization (object pooling tuning, caching) — P4
- Debug visualizers (spec tree, drop zones, overlay) — P4
- Godot-specific extensions (physics, 3D, multiplayer) — P5
- Fuzz/bench/CI port — Phase 2+

## Success Criteria

- [ ] `godot --headless --path . --editor --quit` loads plugin without errors
- [ ] All 8 built-in elements instantiate and implement protocol correctly
- [ ] `layer_elements()` correctly flattens ID'd element trees
- [ ] `lerp_element()` interpolates transforms, colors, numbers at t=0.5
- [ ] `SyncLayer.sync()` creates/updates/removes Nodes in SceneTree
- [ ] Object pool acquires/releases without leaks
- [ ] COBYLA converges for simple quadratic objective
- [ ] Unit tests pass for all above