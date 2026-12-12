# Design

## Context

Upstream reference: `../dragology/src/demos` (read-only). Current parity: 92 ported / 14 not-applicable / 0 todo; 25 ported demos remain `close` (`docs/upstream-demo-parity.md`). Goal is to narrow each close gap with evidence; reclassify to `equivalent` only when core behavior/simplicity nearly match.

## Goals / Non-Goals

**Goals**
- Review all 25 close demos against upstream source.
- Implement feasible behavior/control/affordance fixes in existing example scripts.
- Update parity verdicts/rationales with concrete evidence.
- Define a documented custom-component API and promotion/default-alternative rule (ADR 0003) so performance-heavy demo visuals have a Godot-native path.

**Non-Goals**
- No Phase 3 touch/multitouch work.
- No core redesign; no demo-only parallel drag system.
- No pixel-perfect clone; no forced `equivalent` when semantics/UI are genuinely simplified.
- No immediate promotion of demo-specific draw nodes into core built-ins unless ADR 0003 Tier 2 criteria are met.

## Per-Demo Direction (initial)

### A. Clear behavior gaps (attempt upgrade first)
- `graph`: endpoint snap/detach/cleanup for attached+free endpoints (closest node `drop_target` + `when_far` vary `{x,y}`, gap 15 + `on_drop` loose-end removal); curved cubic routing, self-loop, sibling port spreading; Alt-create follows connectable head. No core `substate` needed (manual state construction).
- `git-graph-surgery`: deepen reparent semantics where feasible (branch/ghost affordances or clearer rebase result) while keeping static inlets.
- `gantt`: preserve downstream dependency constraint on move/resize interactions where missing.
- `gears`: true meshed rotation (driven gear angle follows driver) with tooth snap.
- `rectangle`: add obvious corner drag handles / 4-corner resize affordance parity.
- `sokoban`: add undo/reset and/or minimal win affordance.
- `simple-triangle`: align active-variant behavior/transition feel to upstream modes (closest glide vs between/snap) as feasible.
- `sprouting-tree`: add local insert affordance (small context control) if feasible; else narrow rationale.
- `tangle`: add twist/poke interaction affordance if feasible within current model.

### B. Upstream already simplified / UI-affordance gaps (review, likely narrow rationale)
- `chain-of-links`: upstream is also 3 fixed modes; confirm gap is only transition smoothness/chaining and document.
- `todo`: upstream has no drag handle; keep close only if real gap remains.
- `tabula`: upstream has no explicit delete affordance either; keep close unless better parity found.
- `robot-arm`: review mode/angle behavior against upstream.
- `aztec-diamond`, `braid`, `catalan-explorer`, `face-creator`, `frobenius-algebra`, `frobenius-tangle`, `graspable-math`, `layout-editor`, `permutation-lab`, `pivot-table`, `plane-partition`, `undo-tree`: inspect; fix concrete small gaps (labels/affordances/config) where low-risk.

## Custom Component API (ADR 0003)

### Decision summary
Use a two-tier model:
- **Tier 1 (default):** `CustomElementWrapper` / `ControlElementWrapper` wrapping a Godot node that implements the Dragology component protocol.
- **Tier 2 (promoted):** core builtin `DragElement` subclass + SyncLayer/engine support, only when promotion criteria are met.

### Protocol (Tier 1)
Wrapped node methods (duck-typed, existing engine contract):
- `_dragology_get_interpolatable_props() -> Dictionary`
- `_dragology_get_bounds() -> Rect2`
- `_dragology_interpolate_props(start_props: Dictionary, end_props: Dictionary, t: float) -> void`

Rules:
- Wrapper default for demo/app-specific visuals.
- Interpolatable props are deterministic visual state only.
- Bounds are local-space and cover the visible/interactive area.
- One batched custom `Node2D` behind a wrapper is the default alternative when many primitives cause node/sync overhead (web/SVGX composed-visual case).

### Promotion rules (Tier 2)
Promote wrapper -> core builtin only when all hold:
- reusable by >=2 demos/examples or generic primitive;
- stable prop/bounds/interpolation schema;
- clear engine benefit (pooling/sync/interpolation/type identity/tests);
- not domain-specific.

Promotion checklist:
- add `addons/dragology/elements/builtin/<name>_element.gd`;
- implement init/clone/reset/props/bounds/interpolation hooks as needed;
- wire `addons/dragology/renderer/sync_layer.gd` create/update/signature;
- wire `addons/dragology/renderer/interpolation_engine.gd` only if default lerp insufficient;
- add tests + at least one example/demo usage.

## Risks / Trade-offs

- [Risk] Some gaps are architectural (true physical simulation, complex rebase UI) -> keep `close` with narrowed rationale.
- [Risk] Behavior changes can regress harness layout checks -> run harness and keep changes local.
- [Risk] "Batched draw" can bypass SyncLayer optimizations if implemented ad hoc -> use wrapper protocol first; promote only with measured need.
- [Trade-off] Prefer small honest improvements over broad rewrites.

## Migration Plan

No migration. Existing demos keep working; parity rows updated. ADR 0003 is proposed and does not change runtime behavior until an implementation task adopts it.

## Open Questions

- For `tangle`, is a minimal twist affordance feasible without new core primitives? (If not, keep close.)
- Which close demo should be the first batched-draw wrapper pilot (twisted-trees recommended)?
