---
status: proposed
date: 2026-12-12
accepted-date:
decision-makers: ["fnaith"]
consulted: []
informed: []
---

# Define custom component API and wrapper-to-builtin promotion rules

## Context and Problem Statement

ADR-0001 established a protocol-driven `DragElement` model and `CustomElementWrapper` for plugging custom Godot nodes into Dragology's speculative render / interpolation / sync pipeline. ADR-0002 extended this with `ControlElementWrapper`. The addon now has a small set of built-in elements (`RectElement`, `CircleElement`, `LineElement`, `PathElement`, `PolygonElement`, `TextElement`, `ImageElement`, `GroupElement`) and demos ported from web/SVGX.

As demo parity work continues (006), some demos need visuals/behaviors that do not map cleanly to existing built-ins (for example batched drawing for many segments, or demo-specific composed visuals). Without a clear rule, demo code may duplicate ad-hoc node logic or add one-off built-ins to core. How should Dragology define the custom component API, and when should a wrapper-based custom component be promoted to a core built-in/default alternative?

## Decision Drivers

* **Godot-native extensibility**: demo/app authors must be able to add custom visuals without forking core.
* **Small stable core**: core built-ins should stay few, generic, and reusable.
* **Performance path**: provide a default alternative for web/SVGX-style composed visuals when many small elements are too costly.
* **Interpolation/sync correctness**: custom components must participate predictably in speculative rendering, interpolation, bounds, and SyncLayer updates.
* **Agent-readability**: rules must be explicit so an agent can choose wrapper vs builtin without guesswork.

## Considered Options

* **Option A (chosen): Two-tier model — wrapper-first, promote-to-builtin by rule**
* **Option B: Wrapper-only (no new core built-ins)**
* **Option C: Built-in-first (add core element for every new demo need)**

## Decision Outcome

Chosen option: **Option A**, because it keeps core small while giving a clear promotion path and a default performance alternative.

### Normative rules

#### Tier 1 — Custom wrapper (default)

Use `CustomElementWrapper` (or `ControlElementWrapper` for Control-based nodes) for demo/app-specific or experimental components.

The wrapped node MUST implement this protocol when it participates in interpolation/sync:

```gdscript
func _dragology_get_interpolatable_props() -> Dictionary:
    # Return numeric/Color/Vector2/Transform-friendly values that define visual state.
    pass

func _dragology_get_bounds() -> Rect2:
    # Return local bounds in the node's local space.
    pass

func _dragology_interpolate_props(start_props: Dictionary, end_props: Dictionary, t: float) -> void:
    # Apply interpolated visual state for t in [0, 1].
    pass
```

Rules:
- Wrapper is the default for one-off/demo-specific visuals.
- The wrapped node owns drawing (`_draw()`, child nodes, shaders, etc.).
- Interpolatable props MUST be deterministic and contain only values the component can interpolate/apply.
- Bounds MUST cover the interactive/visible area used for hit-testing.
- IDs remain owned by the `DragElement` wrapper (`CustomElementWrapper.id`); wrapped node name is not the drag id.
- For Node2D batched drawing, prefer one wrapper + one custom `Node2D` over many tiny built-in elements when profiling shows node/sync overhead.

#### Tier 2 — Core built-in element (promoted)

Promote to a core built-in `DragElement` subclass only when all are true:
- **Reusable**: used by >=2 demos/examples or a clearly generic UI/diagram primitive.
- **Stable schema**: props/bounds/interpolation semantics can be documented as a small API.
- **Engine benefit**: benefits from core type identity (pooling, SyncLayer fast path, interpolation special-case, tests).
- **Not app-specific**: no game/demo domain state embedded in the element.

Promotion requires:
- `addons/dragology/elements/builtin/<name>_element.gd` (`class_name`, extends `DragElement`).
- `_init(id, props)`, field sync, `_dragology_get_interpolatable_props()`, `_dragology_get_bounds()`, `_clone()`, `_reset_for_pool()` as needed.
- `addons/dragology/renderer/sync_layer.gd` support in `_create_builtin_node()` and `_update_builtin_node()` (and content signature if needed).
- `addons/dragology/renderer/interpolation_engine.gd` only when default prop lerp is insufficient.
- Tests under `tests/` and at least one example/demo usage.

#### Default alternative for web/SVGX composed visuals

Use this order:
1. Existing built-ins (`Rect/Circle/Line/Path/Polygon/Text/Image/Group`) when count is small.
2. **Batched custom Node2D behind `CustomElementWrapper`** when a visual is composed of many primitives or needs custom drawing (recommended for performance-sensitive demos such as twisted-trees).
3. Promote to core builtin only when it meets Tier 2 rules.

This preserves the declarative Dragology state/spec model while using Godot-native batched drawing for rendering.

### Consequences

* Good: demo authors get an immediate extension path without core churn.
* Good: performance-sensitive demos can use one batched draw node.
* Good: core built-ins remain reviewable and testable.
* Bad: wrapper components have more per-component responsibility (bounds/props/interpolation).
* Bad: two tiers require discipline; promotion checklist must be followed.

## Implementation Plan

- `docs/decisions/0003-custom-component-api-and-builtin-promotion.md` (new) — this decision.
- `docs/decisions/README.md` — index row.
- `openspec/changes/006-upgrade-close-demos-parity/proposal.md` — include custom component API/default alternative workstream.
- `openspec/changes/006-upgrade-close-demos-parity/design.md` — add design rules and migration/promotion guidance.
- `openspec/changes/006-upgrade-close-demos-parity/tasks.md` — add implementation tasks.
- `openspec/changes/006-upgrade-close-demos-parity/specs/custom-components/spec.md` (new) — requirements/scenarios.
- Follow-up implementation: batched-draw custom component example using `CustomElementWrapper`; promote only if Tier 2 criteria met.

## Verification

1. ADR exists with status `proposed` and required MADR sections.
2. README index includes ADR 0003.
3. OpenSpec 006 contains proposal/design/tasks/spec delta for custom component API.
4. The spec names concrete protocol methods and Tier 2 promotion criteria.
5. A future demo can follow the spec to implement a batched custom draw component without new core builtin.

## Compliance Note (2026-12-12)

Proposed during OpenSpec change `006-upgrade-close-demos-parity` to make custom-component decisions explicit before further demo-performance work. No runtime code behavior changed by this ADR/spec commit.

## Evidence / Follow-up (2026-12-12)

- Pilot implemented (Tier 1): ddons/dragology/examples/batched_draw_pilot_example.gd + ddons/dragology/examples/batched_draw_node.gd (CustomElementWrapper + Node2D._draw()), headless load OK.
- Applied to real demo: 	wisted_trees_3_example.gd / 	wisted_trees_7_example.gd use 	wisted_trees_draw_node.gd for batched fg-edge segments; bg circles/edges remain normal elements to preserve engine interpolation smoothness.
- Core support added (generic, not a builtin element): SyncLayer custom-wrapper apply hook (_dragology_apply_props) and InterpolationEngine._lerp_component_element preserves wrapper props/transform for custom wrapper interpolation.
- Decision (9.5): **Stay Tier 1 for now; do not promote to core builtin.** Reason: current batched payloads are demo-specific (no stable reusable schema across >=2 demos), and benefit is from reduced segment/node count in specific demos. Revisit Tier 2 only when a reusable drawable schema emerges.
