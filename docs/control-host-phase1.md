# Control Host Phase 1 (ADR-0002)

This document describes the Phase 1 Control host MVP implemented for ADR-0002.

## Hosts

- **Node2D host**: `DragController` (`addons/dragology/drag_controller.gd`) remains the Node2D facade. It delegates lifecycle to `DragSession`.
- **Control host**: `ControlDragController` (`addons/dragology/hosts/control_drag_controller.gd`) extends `Control`, handles `_gui_input`, maps local pointer coords, and delegates lifecycle to `DragSession`.
- **Shared core**: `DragSession` (`addons/dragology/core/drag_session.gd`) owns start/move/frame/end, spec compilation, and drop-state commit.

## Pointer Context (Additive)

- `DragFrame.pointer` remains the canonical host-space `Vector2` used by operators.
- Optional metadata: `screen_pointer`, `local_pointer`, `input_device`, `host_space`.
- `DragInitContext` keeps `pointer_start`/`anchor_pos`/`start_state` and adds optional host metadata.

## Control Wrapper Contract

`ControlElementWrapper` (`addons/dragology/elements/control_element_wrapper.gd`) adapts a Control into a DragElement snapshot.

Default extracted/applied properties:
- `position`, `size`, `rotation`, `scale`, `pivot_offset`, `modulate`, `visible`

Custom hooks on wrapped Control (optional):
- `_dragology_get_interpolatable_props() -> Dictionary`
- `_dragology_interpolate_props(start_props, end_props, t) -> void`
- `_dragology_apply_props(props: Dictionary) -> void`
- `_dragology_get_bounds() -> Rect2`

`SyncLayer` treats external wrapped Controls (already parented outside sync canvas) as non-reparented update targets.

## Phase 1 Support Matrix

Supported:
- Node2D host in normal 2D scene.
- Control host MVP in normal UI tree.
- Single pointer mouse/GUI input lifecycle.
- Shared DragSpec/operator/speculative semantics.
- Control wrapper for common Control properties.
- Scaled/transformed Control containers (Phase 2 embedding verification): `ControlDragController` maps GUI pointer via canvas global transform.

Not supported in Phase 1:
- Node2D+Control interleaved in one shared drag canvas.
- Full multitouch/gesture framework.
- Full Camera2D/CanvasLayer/SubViewport embedding matrix.
- Editor visual designer.

## Acceptance Mini-Games

- **Node2D `Mini Inventory`** (`addons/dragology/examples/mini_inventory_example.tscn`): drag items to slots, valid/invalid drop, state commit.
- **Control `Card Hand Manager`** (`addons/dragology/examples/card_hand_manager_example.tscn`): drag/reorder/play card, Control mapping/wrapper, z-order, state commit.

Smoke coverage: `tests/test_mini_games.tscn`.
