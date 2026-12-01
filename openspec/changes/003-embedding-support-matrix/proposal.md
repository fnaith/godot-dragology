# Proposal

## Why

ADR-0002 Phase 1 added dual hosts with a shared drag session, but embedding coverage is still limited to normal Node2D scenes and normal Control UI trees. Real Godot projects embed drag interactions inside `Camera2D`, `CanvasLayer`, scaled UI containers, and `SubViewportContainer`; without explicit coordinate mapping and a tested support matrix, dragging can behave incorrectly when embedded.

## What Changes

- Define and implement a Phase 2 embedding support matrix for Node2D and Control hosts, covering `Camera2D`, `CanvasLayer`, scaled Control containers, and `SubViewportContainer` where feasible.
- Add host/pointer mapping behavior so drag start, move, hit-test, and preview stay correct in supported embedded contexts.
- Add automated tests for each supported embedding case and document supported/unsupported/conditional cases explicitly.
- Keep shared drag semantics, Node2D host backward compatibility, and Control host Phase 1 behavior intact.

## Capabilities

### New Capabilities
- `embedding-support-matrix`: Coordinate mapping, hit-testing, preview behavior, and documented support boundaries for Dragology hosts embedded in Camera2D, CanvasLayer, scaled Control containers, and SubViewportContainer contexts.

### Modified Capabilities
<!-- None. No main specs exist yet; Phase 2 adds embedding behavior as a new capability contract. -->

## Impact

- **Code**: `addons/dragology/drag_controller.gd`, `addons/dragology/hosts/control_drag_controller.gd`, `addons/dragology/core/drag_session.gd`, `addons/dragology/renderer/sync_layer.gd`, pointer/context helpers as needed under `addons/dragology/`.
- **APIs**: Additive host coordinate-mapping/internal APIs; no intentional breaking change to Phase 1 public host behavior.
- **Tests**: New embedding-case tests under `tests/`; existing harness and Phase 1 mini-games must remain green.
- **Docs/ADRs**: Implements ADR-0002 Phase 2; references ADR-0001 and ADR-0002; adds support-matrix documentation.

## Out of Scope

- Arbitrary Node2D+Control interleaved dragging in one shared drag canvas.
- Full multitouch/gesture framework.
- Editor visual designer or unified facade API redesign (ADR-0002 Phase 3).
- Guaranteeing every possible nested embedding combination beyond the documented support matrix; unsupported cases must be explicitly documented.
