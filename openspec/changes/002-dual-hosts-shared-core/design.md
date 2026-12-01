# Design

## Context

See `proposal.md` for motivation. ADR-0002 selects dual controllers sharing a core engine. Current implementation is Node2D-only: `DragController extends Node2D` owns input, hit-test, drag lifecycle, and drop transition (`addons/dragology/drag_controller.gd`); `DragFrame.pointer` and `DragInitContext.pointer_start/anchor_pos` are `Vector2` (`renderer/drag_frame.gd`, `renderer/drag_init_context.gd`); `SyncLayer` renders into a Node canvas (`renderer/sync_layer.gd`).

Constraints: GDScript only, Godot 4.7, GL Compatibility, Jolt Physics, addon in `addons/dragology/`, tests in `tests/`, harness `python harness/run.py` is the regression gate. ADR-0001 protocol-driven DragElement model remains.

## Goals / Non-Goals

**Goals:**
- Extract host-agnostic drag session lifecycle into shared core reused by Node2D and Control hosts.
- Add Control host with Control input mapping, hit-test, and write-back.
- Add Control adaptor/wrapper producing DragElement snapshots for speculative rendering.
- Preserve existing Node2D `DragController` behavior/API and existing operator contracts (`frame.pointer`).
- Add tests and at least one Control smoke/example.

**Non-Goals:**
- Arbitrary Node2D+Control interleaving in one shared drag canvas (Phase 1).
- Full multitouch/gesture system.
- Full CanvasLayer/Camera2D/SubViewport support matrix (Phase 2).
- Path curve/arc, bounds-based emerge parity, Cassini oval.

## Phase 1 Support Boundary

Matches ADR-0002 Phase 1 scope:
- **Supported**: Node2D host (`DragController`) in normal 2D scene; Control host MVP in normal UI tree; mouse/pointer single-input drag lifecycle; shared DragSpec/operator/speculative semantics; Control wrapper/adaptor for common Control properties.
- **Not supported in Phase 1**: Node2D+Control interleaved in one shared drag canvas; full multitouch/gesture; full Camera2D/CanvasLayer/SubViewport matrix; editor visual designer.
- **Acceptance targets**: Node2D `Mini Inventory` mini-game, Control `Card Hand Manager` mini-game, existing Node2D examples/harness green.

## Decisions

### 1) Shared drag session core
- **Decision**: Extract lifecycle/state machine into `DragSession` (RefCounted, recommended path `addons/dragology/core/drag_session.gd`). Hosts own input and coordinate mapping; session owns drag state, spec compile, frame execution, result/drop-state commit, and drop transition coordination.
- **Rationale**: Avoids forking operator/spec logic across Node2D and Control hosts; aligns with ADR-0002.
- **Alternative**: Duplicate logic in two controllers — rejected due to drift risk.
- **Interface (recommended)**:
  - `start(pointer_ctx, hit_element_id: String, element: DragElement) -> bool`
  - `move(pointer_ctx) -> void`
  - `end(pointer_ctx) -> Dictionary` / emits result callback
  - `tick(delta: float) -> void` for transition/frame pump if needed
  - Signals/callbacks: `preview_updated(result)`, `state_committed(state)`, `drag_ended(state)`

### 2) Node2D host remains backward-compatible
- **Decision**: Keep `DragController extends Node2D` as Node2D host/facade. It delegates lifecycle to `DragSession` but preserves existing public properties (`draggable`, `initial_state`, `state`, `sync_layer`, status behavior) and existing test usage patterns.
- **Rationale**: Existing examples/tests/harness rely on it; migration cost should be near zero.
- **Alternative**: Rename to `DragController2D` with breaking change — rejected for Phase 1.

### 3) Control host as separate entry point
- **Decision**: Add `ControlDragController extends Control` (recommended path `addons/dragology/hosts/control_drag_controller.gd`). It handles `_gui_input`/mouse filter, maps Control-local/global positions to host drag coordinates, performs hit-test against Control wrapper bounds, and writes back accepted state to Control nodes.
- **Rationale**: Control has different input/layout/coordinate semantics; separate host keeps behavior explicit.
- **Deviation from upstream**: Upstream has DOM/React event model; Godot uses Node2D `_input` and Control `_gui_input`. This is an intentional platform adaptation per ADR-0002.

### 4) Control adaptor/wrapper -> DragElement snapshot
- **Decision**: Add `ControlElementWrapper` (recommended `addons/dragology/elements/control_element_wrapper.gd`) implementing DragElement-compatible snapshot/protocol. Default maps common Control properties: `position`, `size`, `rotation`, `scale`, `pivot_offset`, `modulate`, `visible`. Custom Controls can override hooks/methods for extract/apply/hit-test/bounds.
- **Rationale**: Preserves ADR-0001 protocol model and lets users bring existing Controls without base-class change.
- **Alternative**: Parallel ControlDragElement hierarchy — rejected; high duplication and poor ergonomics.

### 5) Backward-compatible pointer context
- **Decision**: Extend `DragFrame` and `DragInitContext` additively. Keep `pointer: Vector2` and `pointer_start: Vector2` as canonical host-space coordinates used by existing operators. Add optional fields/methods for host metadata (e.g., `input_device`, `screen_position`, `host_space`) only as needed; defaults preserve current behavior.
- **Rationale**: Existing operators/tests depend on `frame.pointer`. Additive evolution avoids fork.
- **Alternative**: Replace Vector2 with object — rejected as breaking.

### 6) Sync/canvas abstraction
- **Decision**: Make `SyncLayer` host-aware. Keep current Node2D behavior as default. For Control host, support a Control display target/canvas adapter so preview nodes/Control snapshots can be placed and updated correctly. Reuse stacking and node pooling where applicable.
- **Rationale**: Rendering/speculative semantics should be shared; only display target differs.
- **Risk**: Control layout systems fight manual positioning — mitigate by using a dedicated preview container Control with top-left/min-size/full-rect assumptions documented for Phase 1.

## Risks / Trade-offs

- [Core extraction regression] → Keep `DragController` facade, run full harness after each extraction step, add characterization tests before refactor.
- [Control layout/write-back conflicts] → Limit Phase 1 to documented supported Control properties/containers; wrapper hooks allow custom behavior.
- [Coordinate mapping bugs with scale/offset] → Add focused unit/smoke tests for Control position, pivot, scale, and parent offset cases supported in Phase 1.
- [SyncLayer complexity growth] → Separate host-specific node creation/update helpers; avoid operator/spec forks.
- [API surface duplication] → Document parity matrix; share session/core implementation and test both hosts through common scenarios where possible.

## Migration Plan

1. Add characterization tests for current `DragController` behavior.
2. Extract `DragSession` without changing Node2D API; keep harness green.
3. Extend DragFrame/DragInitContext additively.
4. Add ControlElementWrapper and Control host MVP.
5. Add Control sync/canvas support and Control example/smoke tests.
6. Update docs/support matrix; no data migration required. Rollback by reverting Phase 1 commits (no persistent format change).

## Open Questions

- Exact class/file names for host and session (`ControlDragController` vs `DragHostControl`, `DragSession` vs `DragEngineCore`) — can be finalized at implementation start if API docs/tests are updated consistently.
- Whether Control preview uses real Control clones, lightweight Control proxies, or Node2D-drawn proxies inside a Control canvas — decide during Phase 1 prototype with performance/faithfulness check.
