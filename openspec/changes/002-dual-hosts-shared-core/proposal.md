# Proposal

## Why

ADR-0001 delivered a Node2D-only Dragology core. Godot projects commonly separate Node2D world content from Control UI, and the current `DragController`/`DragFrame`/`SyncLayer` assumptions are Node2D/mouse-centric. ADR-0002 decides to support Godot-native interaction by introducing dual hosts sharing a core drag engine, so Control dragging can be added without forking operator semantics.

## What Changes

- Extract host-agnostic drag session lifecycle from `DragController` into a shared core used by Node2D and Control hosts.
- Keep `DragController` as backward-compatible Node2D host; add a Control host for Control input, hit-testing, and coordinate mapping.
- Add Control adaptor/wrapper path that produces `DragElement` snapshots for speculative rendering and writes accepted drag results back to Control properties.
- Evolve pointer/frame/init context to carry host-aware pointer data while preserving existing `pointer`/`pointer_start` Vector2 behavior.
- Extend sync/canvas abstraction so speculative previews can render in a Control host without duplicating operator/spec logic.
- Add Control-focused tests and two small acceptance mini-games: Node2D `Mini Inventory` and Control `Card Hand Manager`, with smoke coverage.

## Capabilities

### New Capabilities
- `control-host`: Control drag host, Control pointer/input mapping, Control element wrapper/adaptor contract, Control preview/write-back behavior, and Control acceptance coverage.

### Modified Capabilities
- `drag_spec`: `DragFrame` and `DragInitContext` gain backward-compatible host/pointer context requirements for dual-host dragging.
- `sync_layer`: Sync/canvas responsibilities expand to support Control-host rendering while preserving existing Node2D sync behavior.

## Impact

- **Code**: `addons/dragology/drag_controller.gd`, `addons/dragology/renderer/drag_frame.gd`, `addons/dragology/renderer/drag_init_context.gd`, `addons/dragology/renderer/sync_layer.gd`, `addons/dragology/elements/custom_element_wrapper.gd` or new wrapper/core files under `addons/dragology/`.
- **APIs**: New Control host API; backward-compatible Node2D `DragController` API; additive pointer-context fields.
- **Tests**: new Control host/wrapper/coordinate mapping tests; existing harness and Node2D example tests must remain green.
- **Docs/ADRs**: implements ADR-0002; references ADR-0001.

## Out of Scope

- Arbitrary Node2D+Control interleaved dragging in one shared drag canvas (Phase 1 non-goal).
- Full multitouch/gesture framework; only extensibility hooks considered.
- Full CanvasLayer/Camera2D/SubViewport embedding matrix (Phase 2).
- Path curve/arc parity, bounds-based emerge parity, Cassini oval, editor visual designer.
