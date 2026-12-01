---
status: accepted
date: 2026-11-30
accepted-date: 2026-11-30
decision-makers: ["fnaith"]
consulted: []
informed: []
---

# Adopt a Godot-native interaction and embedding strategy with dual controllers sharing a core engine

## Context and Problem Statement

ADR-0001 established a protocol-driven custom `DragElement` model and speculative detached element trees for the Dragology Godot addon. The 001-core-skeleton change implemented that model for Node2D-oriented dragging: `DragController` is a `Node2D`, listens to `_input` mouse events, hit-tests global bounds, builds `DragFrame.pointer` as a `Vector2`, and renders through `SpeculativeRenderer` + `SyncLayer`.

The next phase needs Godot-native UI and embedding support. Godot projects commonly separate Node2D game-world content from Control UI content (often via `CanvasLayer`), and the two systems use different coordinate, layout, and input conventions. How should Dragology support Node2D and Control dragging while preserving one dragging semantics core and keeping custom nodes easy to plug in?

## Decision Drivers

* **Godot-native support**: "In theory, support it if feasible" — Control-based UI dragging should be possible without forcing users into Node2D workarounds.
* **Preserve core semantics**: DragSpec, operators, DistanceMinimizer, interpolation, speculative rendering, and drop semantics should remain shared.
* **Custom node ergonomics**: Users must be able to bring existing custom Node2D/Control nodes with minimal ceremony.
* **Coordinate correctness**: Pointer mapping must be explicit for Node2D canvas, Control, Camera2D/subviewport-adjacent cases, and scaled/offset containers.
* **Backward compatibility**: Existing Node2D examples, tests, and harness behavior must keep passing.
* **Agent executability**: The decision must define concrete contracts, affected paths, migration, and verification.

## Considered Options

* **Option 1: Single dual-mode DragController** — one controller handles Node2D and Control.
* **Option 2: Dual controllers sharing a core engine** — Node2D and Control hosts share a common drag engine/protocols.
* **Option 3: Control via SubViewport/proxy only** — keep core Node2D-only, embed Control through viewport proxies.

## Decision Outcome

Chosen option: **Option 2: Dual controllers sharing a core engine**, because it matches Godot's normal separation between Node2D and Control while preserving one dragging semantics core. It avoids forcing Node2D/Control interleaving into one canvas and keeps custom-node integration focused on shared wrapper/protocol contracts rather than host duplication.

### Consequences

* Good, because Node2D and Control hosts can each use native Godot input/hit-test/coordinate APIs.
* Good, because DragSpec/operators/interpolation/speculative core remain reusable and semantically consistent.
* Good, because custom Control nodes can be adapted through wrappers without changing their base class.
* Bad, because the codebase gains two host surfaces and needs careful API/documentation parity.
* Bad, because pointer/frame/context abstractions must be introduced without regressing existing Node2D behavior.
* Neutral, because some Godot embedding cases (SubViewport, CanvasLayer, complex layout) will be phased and explicitly bounded.

## Implementation Plan

This ADR defines the target architecture and a phased implementation plan. Phase 1 is required before claiming Control support; later phases extend embedding coverage.

### Target Architecture

* **Shared drag engine/core**: Extract host-agnostic drag session logic from `DragController` into an internal core (recommended name: `DragSession` or `DragEngineCore`, RefCounted/plain class). Responsibilities: start/move/end lifecycle, compile spec via `DragSpecToBehavior`, run frame, maintain `current_result`, drop transition state, commit `drop_state`.
* **Node2D host**: Keep `DragController` as the Node2D host for backward compatibility. It should become a thin adapter over the shared core. Existing public fields/callback shape (`draggable`, `initial_state`, `state`, drag lifecycle) remain compatible unless explicitly deprecated with aliases.
* **Control host**: Add a Control host (recommended name: `DragControllerControl` or `ControlDragHost`) extending `Control` (or `Container`-friendly Control) with parallel API to Node2D host. It handles Control input (`_gui_input` / mouse filter), Control-local hit-testing, and Control property write-back.
* **Element modeling**:
  - Node2D/custom nodes continue using `DragElement` protocol / `CustomElementWrapper`.
  - Controls are integrated through **Control adaptor/wrapper -> DragElement snapshot**. Default wrapper covers common properties: `position`, `size`, `rotation`, `scale`, `pivot_offset` (if applicable), `modulate`, `visible`, `z_index`/ordering metadata as needed.
  - Custom Control support is provided by overridable hooks/protocol (recommended): extract props, apply props, compute bounds, optional hit-test override. Do not require users to subclass a parallel ControlDragElement hierarchy.
* **Pointer/frame context**: Evolve `DragFrame` and `DragInitContext` from raw `Vector2`-only assumptions to a pointer context that can carry host-agnostic data while preserving existing `pointer`/`pointer_start` behavior.
  - Recommended minimum: `pointer` (Vector2, host canvas/local space used by operators), `global_pointer` or `screen_pointer` when available, `input_device`/`event_index` optional.
  - Provide adapters so existing operators that read `frame.pointer` continue working unchanged.
* **Hit-testing**: Host-specific. Node2D host keeps global-bounds hit-testing for Node2D elements. Control host uses Control rect/hit-test (`get_global_rect`, `gui_input`, or explicit pick) and maps to host-local coordinates before passing to core.
* **Rendering/sync**: Reuse `SpeculativeRenderer` and interpolation. Sync layer may need a host-aware canvas abstraction (Node2D canvas vs Control canvas) or parallel sync strategies. Do not duplicate operator/spec logic.
* **Embedding boundaries**:
  - Supported Phase 1: Node2D host in normal 2D scene; Control host in normal UI tree.
  - Phase 2+: CanvasLayer, Camera2D zoom/offset, SubViewport/SubViewportContainer, mixed UI overlays.
  - Explicit non-goal: arbitrary Node2D+Control interleaved dragging inside one shared drag canvas in Phase 1.

### Phased Plan

#### Phase 1 — Core extraction and Control host MVP

* **Affected paths**:
  - `addons/dragology/drag_controller.gd` — extract shared drag-session logic; keep backward-compatible Node2D host behavior.
  - `addons/dragology/renderer/drag_frame.gd` — add backward-compatible pointer context fields/accessors.
  - `addons/dragology/renderer/drag_init_context.gd` — add host/pointer context fields as needed.
  - `addons/dragology/renderer/sync_layer.gd` and/or new sync abstraction — support Control canvas updates or provide Control-specific sync path.
  - New files (recommended): `addons/dragology/core/drag_session.gd`, `addons/dragology/hosts/control_drag_controller.gd`, `addons/dragology/elements/control_element_wrapper.gd` (names may vary, but responsibilities must be separated).
  - `tests/` — add Control host/wrapper tests; keep existing Node2D tests unchanged.
  - `addons/dragology/examples/` — add two small acceptance games: Node2D `Mini Inventory` and Control `Card Hand Manager`.
* **Dependencies**: No new external dependencies. GDScript/Godot built-ins only.
* **Patterns to follow**:
  - ADR-0001 protocol-driven element model; wrapper/adaptor pattern like `CustomElementWrapper`.
  - Keep `DragSpec`/`Operator` API stable; operators consume `DragFrame.pointer` as before.
  - Use `python harness/run.py` as regression gate.
* **Patterns to avoid**:
  - Do not fork operator logic for Control.
  - Do not require custom Control users to inherit a special drag base class.
  - Do not silently change Node2D hit-test/coordinate semantics.
  - Do not claim SubViewport/Camera2D/CanvasLayer support without tests.
* **Configuration**: None required; addon remains GDScript-only.
* **Migration steps**:
  - Keep `DragController` working for existing Node2D scenes.
  - If internal APIs move, provide compatibility aliases/wrappers for one release cycle.
  - Document Control host usage and wrapper hook contract in README/docs.

#### Phase 2 — Embedding coverage

* Add tested support matrix for `CanvasLayer`, `Camera2D`, scaled containers, and `SubViewportContainer` cases where feasible.
* Add pointer mapping tests per case; document unsupported cases explicitly.

#### Phase 3 — Ergonomics and advanced input

* Evaluate touch/multitouch/pointer index abstraction.
* Add editor/debug affordances for host and wrapper inspection.
* Consider optional unified facade only if it does not obscure host-specific coordinate rules.

### Verification

- [ ] `python harness/run.py` passes with no regressions in existing Node2D suites.
- [ ] Existing Node2D examples (`simple_switch`, `slider`, `three_way_switch`, `reorderable_list`, `rotary_dial`, `timeline`) still pass smoke/headless tests.
- [ ] New Control host can start/move/end drag through a Control input path and commit `drop_state`.
- [ ] A custom Control can be dragged via default Control wrapper without changing its base class.
- [ ] A custom Control with wrapper hook override can expose/apply at least one custom interpolatable property during speculative drag.
- [ ] `DragFrame.pointer` remains backward-compatible for existing operators/tests; new pointer-context fields do not break existing callers.
- [ ] Node2D acceptance mini-game `Mini Inventory` is added and covered by harness/smoke test (drag item, slot drop target, valid/invalid drop, state commit).
- [ ] Control acceptance mini-game `Card Hand Manager` is added and covered by harness/smoke test (drag card, reorder/play target, Control mapping/wrapper, z-order, state commit).
- [ ] Docs include a support matrix stating Phase 1 supported/unsupported embedding cases.

## Pros and Cons of the Options

### Option 1: Single dual-mode DragController

One controller detects/handles both Node2D and Control nodes in the same API.

* Good, because users see one entry point.
* Good, because shared state/lifecycle code is naturally centralized.
* Bad, because Node2D and Control coordinate/layout/input systems differ significantly; one class accumulates branching and edge cases.
* Bad, because arbitrary interleaving expectations become likely, increasing complexity and bug surface.

### Option 2: Dual controllers sharing a core engine

Separate Node2D and Control hosts, shared drag engine and element/spec/operator protocols.

* Good, because host-specific input and coordinate mapping stay explicit and testable.
* Good, because custom node support is a wrapper/protocol concern, reusable across hosts.
* Good, because existing Node2D behavior can be preserved while Control support matures.
* Bad, because there are two public host APIs to document and keep behaviorally aligned.
* Bad, because extracting the core from current `DragController` requires careful refactor discipline.

### Option 3: Control via SubViewport/proxy only

Keep core Node2D-only and represent Control UI through embedded viewports/proxies.

* Good, because initial implementation cost is lower.
* Good, because Node2D core remains mostly unchanged.
* Bad, because it gives poor Godot-native Control ergonomics.
* Bad, because layout, focus, input, and scaling behavior become proxy complications.
* Bad, because it conflicts with the "support it if feasible" direction for Control users.

## More Information

* Related: [ADR-0001](0001-adopt-protocol-driven-element-model-for-dragology-port.md) — protocol-driven custom node element model.
* Related: `openspec/changes/archive/2026-11-30-001-core-skeleton/` — completed core skeleton.
* User-confirmed clarification: dual controllers are suitable for custom nodes when the shared core defines clear wrapper/protocol contracts; Node2D custom nodes use DragElement/CustomElementWrapper path, Control custom nodes use Control adaptor/wrapper snapshot path.
* Revisit triggers:
  - If Godot 4.x Control/Node2D input or transform APIs change significantly.
  - If Phase 2 embedding cases show that host split causes unacceptable duplication.
  - If a unified facade can be added without hiding coordinate/host semantics.
* Follow-up candidates (separate ADR/change, not this ADR): Path curve/arc support strategy; bounds-based emerge interpolation parity; Cassini oval parity.
