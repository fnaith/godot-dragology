# Design: Core Skeleton (001-core-skeleton)

**Related**: ADR-0001, proposal.md, specs/  
**Status**: Implemented baseline with partial P2/P4 polish remaining (synced 2026-11-29)

---

## Architecture Overview

> Synthesized from ADR-0001 and current implementation (2026-11-29); not a direct copy of upstream paper figures.

```mermaid
flowchart TD
    A["Developer Render Function<br/>(state, dragged_id) -> DragElement"] --> B["DragSpec / DragSpecToBehavior.compile()"]
    B --> C["Operator Graph<br/>primitives + modifiers + combinator"]
    C --> D["SpeculativeRenderer / InterpolationEngine<br/>layer_elements, stacking, lerp/fade, transitions"]
    D --> E["SyncLayer<br/>create/update/remove/reorder, node pool, z-order"]
    E --> F["Godot SceneTree Display"]

    G["DragController<br/>input lifecycle, anchor capture, 150ms drop transition"] --> B
    G --> E
```

Runtime input is coordinated by `drag_controller.gd` (pointer lifecycle, anchor capture, 150ms cubic drop transition).

---

## Actual File Structure (addon)

```
addons/dragology/
├── plugin.cfg
├── plugin.gd
├── drag_controller.gd
├── elements/
│   ├── drag_element.gd
│   ├── custom_element_wrapper.gd
│   └── builtin/
│       ├── builtin_factory.gd
│       ├── rect_element.gd
│       ├── circle_element.gd
│       ├── line_element.gd
│       ├── polygon_element.gd
│       ├── path_element.gd
│       ├── text_element.gd
│       ├── group_element.gd
│       └── image_element.gd
├── specs/
│   ├── drag_spec.gd
│   ├── drag_spec_builder.gd
│   └── drag_spec_to_behavior.gd
├── renderer/
│   ├── drag_frame.gd
│   ├── drag_init_context.gd
│   ├── drag_result.gd
│   ├── speculative_renderer.gd
│   ├── interpolation_engine.gd
│   ├── sync_layer.gd
│   └── transform_utils.gd
├── ops/
│   ├── operator.gd
│   ├── modifier.gd
│   ├── primitive.gd
│   ├── primitives/
│   │   ├── fixed_op.gd
│   │   ├── vary_op.gd
│   │   ├── closest_op.gd
│   │   ├── between_op.gd
│   │   ├── drop_target_op.gd
│   │   └── switch_to_state_and_follow_op.gd
│   ├── modifiers/
│   │   ├── during_op.gd
│   │   ├── on_drop_op.gd
│   │   ├── with_branch_transition_op.gd
│   │   ├── with_chaining_op.gd
│   │   ├── with_drop_transition_op.gd
│   │   ├── with_floating_op.gd
│   │   ├── with_overlay_op.gd
│   │   └── with_snap_radius_op.gd
│   └── combinators/
│       └── when_far_op.gd
├── math/
│   ├── cobyla_optimizer.gd
│   └── distance_minimizer.gd
├── utils/
│   ├── delaunay.gd
│   └── paths.gd
└── examples/
    ├── switch_example.gd/.tscn
    ├── three_way_switch_example.gd/.tscn
    ├── reorderable_list_example.gd/.tscn
    ├── slider_example.gd/.tscn
    ├── rotary_dial_example.gd/.tscn
    └── timeline_example.gd/.tscn
```

Tests live in repo `tests/`; harness in `harness/cli.gd` + `harness/run.py`.

---

## Class / Module Responsibilities (current)

- **Elements**: `DragElement` base protocol + built-ins + `CustomElementWrapper`.
- **Specs**: `DragSpec` AST, `d.*` builder, behavior compiler.
- **Renderer**: frame/result/context types, speculative layering, interpolation, sync, transform utils.
- **Ops**: 6 primitives, 1 combinator, 8+ modifier implementations (15 operators total delivered).
- **Math/Utils**: `COBYLAOptimizer` (penalty/Nelder-Mead path), `DistanceMinimizer` (warm-start/per-param scaling), `Delaunay` projection weights, `Paths`.
- **Controller**: `DragController` handles input, anchor capture, drag lifecycle, 150ms drop transition.

---

## Node Support Matrix

| Category | Dragology element / wrapper | SyncLayer / Godot node | Status | Notes |
|---|---|---|---|---|
| Built-in (Node2D) | `CircleElement` | `Node2D` container + `Polygon2D` fill + optional `Line2D` stroke | Supported | Rendered as polygon approximation. |
| Built-in (Node2D) | `LineElement` | `Line2D` | Supported | Stroke/width mapped from element props. |
| Built-in (Node2D) | `PolygonElement` | `Polygon2D` | Supported |  |
| Built-in (Node2D) | `GroupElement` | `Node2D` | Supported | Container/grouping node. |
| Built-in (Control) | `RectElement` | `ColorRect` | Supported | Control-based node; positioned/sized by SyncLayer. |
| Built-in (Control) | `TextElement` | `Label` | Supported | Control-based node; font size/alignment handled in SyncLayer. |
| Built-in (Sprite2D) | `ImageElement` | `Sprite2D` | Supported | Texture mapped from element props. |
| Built-in (Node2D) | `PathElement` | `Node2D` container + `Polygon2D` fill + `Line2D` stroke | Supported (baseline) | Supports M/L/H/V/Z path parsing in SyncLayer; curves/arcs not yet supported. |
| Custom | `CustomElementWrapper` | Wrapped `Node` added directly | Partial / protocol-dependent | Uses wrapped node's `_dragology_*` methods when present. Bounds fallback includes `Control.get_rect()`. |
| Custom Control | Godot `Control` via wrapper/protocol | Wrapped `Control` | Not first-class | No dedicated ControlElement/builtin mapping. Control layout/anchors/container semantics, Node2D vs Control coordinate differences, and reparent/pool lifecycle need explicit design before broad support. |

---

## Key Design Decisions / Deviations

- **ADR-0001 preserved**: protocol-driven custom node element model, speculative detached element trees, SyncLayer bridge.
- **Grab semantics**: `DragInitContext.anchor_pos` is pointer grab point in dragged element local space; ops compute grab via `global_transform * ctx.anchor_pos`.
- **BetweenOp**: Delaunay convex-hull projection weights for 3-way parity; 2-point visual rubberband overshoot.
- **Transitions**: drop transition in `DragController`; branch transition blends preview/grab_pos in `WithBranchTransitionOp`.
- **Interpolation**: id-based child pairing; typed-field sync; global transform update after lerp.
- **Stacking/z-order**: sibling-index included in stacking path; SyncLayer clamps z_index to `CANVAS_ITEM_Z_MAX` and relies on `move_child` ordering for relative paths.
- **Optimization deviation**: full COBYLA linear approximation not implemented; current penalty-based Nelder-Mead + DistanceMinimizer passes 13/13 ported optimization tests. Upstream Cassini oval remains todo upstream.
- **Transform system**: implemented in `renderer/transform_utils.gd` (not a separate top-level module); edge-case serialization audit still pending.

---

## Verification

- `python harness/run.py` passes: P0+P1 13, optimization 13, transform 24, interpolation 22, paths 25, P2 48, natural-neighbor 10, examples 6.
- User visual parity acceptance against upstream demos: completed 2026-11-29.
- Remaining verification gaps: Beckett screenshot+odiff baselines in main repo; performance profiling for micro-stutter; additional upstream test ports.
