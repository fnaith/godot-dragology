# Design

## Context

ADR-0002 Phase 1 introduced `DragSession`, a Node2D `DragController` facade, and a `ControlDragController` MVP. Hosts currently map pointers directly (`get_global_mouse_position()` for Node2D, `event.position` for Control GUI input) and `SyncLayer` renders to a host-provided canvas. This works for normal scenes/UI trees, but embedded contexts change coordinate spaces. See `proposal.md` for motivation and `specs/embedding-support-matrix/spec.md` for requirements.

## Goals / Non-Goals

**Goals:**
- Make supported embedding cases behave correctly by defining host-local drag coordinate mapping rules.
- Cover ADR-0002 Phase 2 named cases: `Camera2D`, `CanvasLayer`, scaled Control containers, `SubViewportContainer`.
- Publish a support matrix with supported/conditional/unsupported status and test references.
- Preserve Phase 1 Node2D/Control behavior and shared drag semantics.

**Non-Goals:**
- Arbitrary Node2D+Control interleaved dragging in one shared drag canvas.
- Full multitouch/gesture framework.
- Phase 3 unified facade/editor tooling.
- Claiming support for undocumented nested embedding combinations.

## Decisions

### 1. Host-owned coordinate mapping, shared drag-space semantics
- **Decision**: Hosts remain responsible for converting input events to the drag session's host-local `Vector2` pointer. `DragSession`, operators, and `DragSpec` continue to consume `DragFrame.pointer` as host drag-space coordinates.
- **Rationale**: Preserves ADR-0002 separation and avoids operator forks. Embedding differences are input/canvas concerns.
- **Alternatives**: Move all mapping into `DragSession` (rejected: session would need host/viewport knowledge); add embedding-specific operators (rejected: violates shared semantics).

### 2. Node2D mapping uses canvas-aware global mouse position and same-canvas assumptions
- **Decision**: `DragController` continues to use `get_global_mouse_position()` for pointer mapping, with tests validating `Camera2D` and supported `CanvasLayer` configurations. If a case requires explicit canvas transform conversion, add a small helper in Node2D host path (e.g. `_pointer_for_event` / canvas-to-local conversion) without changing public behavior.
- **Rationale**: Godot's Node2D global mouse position is camera-aware in normal canvas use; keeping the default minimizes regression.
- **Alternatives**: Always convert from screen/viewport coordinates manually (rejected initially: higher regression risk; can be used if tests prove necessary).

### 3. Control mapping relies on GUI-local input and scaled-container tests
- **Decision**: `ControlDragController` continues to treat `_gui_input` local `event.position` as drag-space pointer for the host Control. Add tests for scaled/transformed Control containers; if local event position is insufficient in a supported case, map through `get_global_transform_with_canvas().affine_inverse() * event.global_position` or equivalent host-local conversion.
- **Rationale**: GUI input already provides Control-local coordinates; scaled containers are the main Phase 2 risk.
- **Alternatives**: Use screen/global position everywhere (rejected: breaks Control-local semantics and existing behavior).

### 4. SubViewport support is matrix-driven and explicit
- **Decision**: Implement and test only SubViewportContainer cases that can be made correct with clear mapping rules; mark others conditional/unsupported in docs. Do not silently accept broken behavior.
- **Rationale**: SubViewport input propagation and coordinate spaces vary by configuration; explicit matrix prevents false confidence.
- **Alternatives**: Blanket SubViewport support claim (rejected: high risk); blanket exclusion (rejected: conflicts with "work normally when embedded" goal).

### 5. Support matrix as test-backed documentation
- **Decision**: Add `docs/embedding-support-matrix.md` (or extend Phase 1 doc) listing each named case, status (Supported/Conditional/Unsupported), host type, test file, and notes.
- **Rationale**: Makes "works when embedded" concrete and auditable.
- **Alternatives**: Only code comments (rejected: not discoverable).

## Risks / Trade-offs

- [Camera2D/CanvasLayer assumptions differ across Godot setups] → Add focused headless tests per named case; keep fallback to explicit transform conversion if needed.
- [SubViewport coordinate mapping may be configuration-dependent] → Document supported configuration narrowly; mark others conditional/unsupported with rationale.
- [SyncLayer canvas assumptions may break in embedded canvases] → Validate that preview nodes are created in the same host canvas; add tests before changing sync behavior.
- [More embedding tests increase harness runtime] → Keep tests small/deterministic, reuse existing harness patterns.

## Migration Plan

- No migration expected for Phase 1 users in normal scenes/UI trees.
- Add documentation for embedding support matrix and any required host configuration.
- Rollback: revert Phase 2 mapping changes; Phase 1 hosts remain intact.

## Open Questions

- Which exact `SubViewportContainer` configurations are feasible to mark Supported in headless tests (stretch, scale, mouse filter/input passthrough combinations)? Resolve during implementation by testing and documenting outcomes; do not mark unsupported-by-default cases as Supported without a passing test.
