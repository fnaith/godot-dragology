---
status: accepted
date: 2026-11-29
accepted-date: 2026-11-30
decision-makers: ["fnaith"]
consulted: []
informed: []
---

# Adopt a protocol-driven custom node element model for the Dragology Godot addon port

## Context and Problem Statement

The workspace contains two projects: the upstream `dragology` (a TypeScript/React/SVG library for declarative dragging, by Joshua Horowitz et al.) and a fresh `godot-dragology` (Godot 4.7 + Jolt Physics + Beckett MCP editor plugin). The goal is to **port Dragology to a Godot addon** (`godot-dragology/addons/dragology/`), using the upstream demos as test data, reproducing core functionality, then extending with Godot-native features (physics, scenes, multiplayer, etc.).

Before building the addon skeleton, we must decide on the **rendering model** and **language**. This decision affects the entire architecture.

The upstream Dragology library (per its paper "Declarative Dragging", UIST '26) is built on three requirements (§9):
1. Speculative rendering of candidate states
2. Extracting visual attributes (position, bounds) from those renders
3. Interpolating between those attributes

Upstream uses React + SVG DOM trees for this. Godot has a SceneTree with Nodes—this decision determines how we map the upstream model to Godot.

## Decision Drivers

* **Godot 4.7**, **GDScript**, Jolt Physics, GL Compatibility renderer
* Upstream `../dragology` is read-only reference/test data; must not be modified
* Addon lives at `godot-dragology/addons/dragology/`; this ADR lives in the worktree's `docs/decisions/`
* Current Godot project is an empty shell (no scenes/scripts yet)
* **Developers must be able to bring custom Godot Node/Scene elements**, and the addon **shall define a unified protocol for interpolation & measurement** (this is a deliberate deviation from upstream's opaque React components)
* Upstream paper §9: platforms without element trees (WebGL, Canvas) are unsuitable; Godot's SceneTree satisfies the three requirements
* Performance risk (§9 footnote 8): speculative rendering init cost scales quadratically with state count (512 states → >1500ms init); per-frame <15ms. Protocol's measurement/interpolation must stay cheap.
* **State space reasoning is "brain-twisting" (§8.3)** — API must lower cognitive load for enumerating reachable states; `DragSpecBuilder` should provide helpers (reinsertAt, moveItem, etc.)
* **Composition reduces friction (§8.2)** — operator chaining must be ergonomic (`spec.withFloating().whenFar(...)` one-liner); avoid over-nested builder patterns
* **Automatic interpolation of non-dragged props is a feature (§8.4)** — `interpolation_engine` defaults to interpolating ALL interpolatable props (position, color, scale, path, etc.), not just dragged element
* **Exploration cheapness (§8.5)** — small code changes → big behavior changes; API surface must be small, composable; `d.*` builder is primary entry point
* **Spatial ambiguity throws error (§9)** — `DragResult` must detect coincident drop targets; protocol `get_bounds` must be precise
* Phase 1 scope: **core operators + representative acceptance examples**; NOT all 157 demos, NOT Godot-specific extensions (physics/3D/multiplayer), NOT fuzz/bench/CI port
* Only writing this ADR now; no code skeleton yet

## Considered Options

* **Option A: Data IR + immediate-mode `_draw()`** — Render function produces a lightweight data structure (draw commands), speculative renders are cheap data trees; final blended result executed in a single `Control._draw()`. Hit-testing & measurement must be reimplemented.
* **Option B: SceneTree mirror** — Render function creates/updates actual Godot Nodes off-screen for speculative states. Expensive, complex lifecycle (must never enter SceneTree), poor fit for upstream's speculative model.
* **Option C: Hybrid (dual representation)** — Speculative renders use data IR; final result synced to real SceneTree. Two render paths to keep in sync; highest engineering effort.
* **Option D: Single custom node element model with component protocol (SELECTED)** — One element class hierarchy used for both speculative and displayed trees. Speculative trees are detached Node hierarchies (never in SceneTree); blended attributes pushed to real SceneTree by ID. Custom Godot Nodes/Scenes participate via a protocol (`_dragology_get_interpolatable_props`, `_dragology_get_bounds`, `_dragology_interpolate_props`).

## Decision Outcome

Chosen option: **"Single custom node element model with component protocol"**, because:
- Matches upstream's mental model: the DOM *is* the scene tree (paper §5, §9)
- Godot's SceneTree natively satisfies the three D2 requirements (speculative render → extract → interpolate)
- Custom Godot Nodes/Scenes can fully participate in interpolation & measurement via protocol (not opaque black boxes), enabling Godot-native extensions
- Simplest mental model for addon users: one element system everywhere
- Best foundation for Godot-specific extensions (physics, Control integration, scene composition)

### Consequences

* Good, because speculative rendering uses the same element code path as display (no dual implementation)
* Good, because custom Godot Nodes/Scenes are first-class participants, not escape hatches
* Good, because Godot-native features (physics bodies, Tween, AnimationPlayer, MultiplayerSynchronizer) compose naturally
* Bad, because speculative trees must be carefully managed (object pooling, never enter SceneTree) to avoid init overhead
* Bad, because protocol adds surface area (get/interpolate props, bounds) that every custom element must implement correctly
* Neutral, because deviation from upstream's opaque-component model is intentional and documented here

## Implementation Plan

### Affected paths

**Addon code (published to Asset Library):**
```
godot-dragology/addons/dragology/
├── plugin.cfg
├── plugin.gd
├── elements/
│   ├── drag_element.gd          # Base element class (id, transform stack, z-index protocol)
│   ├── drag_element_protocol.gd # Protocol interface: get/interpolate props, bounds
│   ├── builtin/                 # Built-in SVG-like elements (Rect, Circle, Path, Text, Group, Line)
│   └── custom_element_wrapper.gd # Wraps arbitrary Godot Node/Scene via protocol
├── ops/
│   ├── primitives/              # fixed, vary, closest, between, drop_target, switch_to_state_and_follow
│   ├── combinators/             # when_far
│   └── modifiers/               # with_floating, with_snap_radius, with_drop_transition, on_drop, during, with_overlay, with_branch_transition, with_chaining
├── specs/
│   ├── drag_spec.gd             # DragSpec AST nodes
│   ├── drag_spec_builder.gd     # d.* API (DragSpecBuilder)
│   └── drag_spec_to_behavior.gd # Compiler: DragSpec + DragInitContext → DragBehavior
├── renderer/
│   ├── drag_behavior.gd         # DragBehavior = DragFrame → DragResult
│   ├── drag_frame.gd            # { pointer: Vector2 }
│   ├── drag_result.gd           # { preview: ElementTree, drop_state: Dict, gap: float }
│   ├── speculative_renderer.gd  # Runs render function on multiple states, builds element trees
│   ├── interpolation_engine.gd  # lerpViews equivalent: interpolates element trees by ID
│   └── sync_layer.gd            # Pushes blended attributes to real SceneTree by ID
└── examples/                    # Demo scenes for users (6 from paper Appendix D)
    ├── switch/
    ├── three_way_switch/
    ├── reorderable_list/
    ├── slider/
    ├── rotary_dial/
    └── timeline/
```

**Test suite (NOT published):**
```
godot-dragology/tests/
├── unit/                        # Unit tests (element protocol, interpolation, COBYLA, etc.)
├── integration/                 # Integration tests (headless runs 6 examples)
├── beckett_regression/          # Beckett screenshot regression baselines & runner
└── acceptance_runner.gd         # Orchestrates all acceptance tests
```

### Dependencies

* None external (pure GDScript). Upstream's COBYLA optimizer (for `vary`) must be ported from `math/cobyla.js` → GDScript.
* Upstream `docs/papers/D2.pdf` (and extracted `D2.txt`) available as reference in this repo.

### Patterns to follow

* **Speculative trees never enter SceneTree** — use `instantiate()` on packed scenes or `DragElement.new()`; pool instances across frames
* **Element identity by `id` string** — globally unique, hyphen-separated (no slashes), matches upstream convention
* **Transform stack as `Transform2D` composition** — `translate * rotate * scale` order matches SVG right-to-left application
* **Protocol methods on custom elements** (duck-typed):
  ```gdscript
  # Returns Dict of interpolatable props { "position": Vector2, "color": Color, "scale": float, ... }
  func _dragology_get_interpolatable_props() -> Dictionary:

  # Returns Rect2 in canvas space
  func _dragology_get_bounds() -> Rect2:

  # Mutates self to interpolated state given start_props, end_props, t (0..1)
  func _dragology_interpolate_props(start_props: Dictionary, end_props: Dictionary, t: float) -> void:
  ```
* **Operator classes mirror upstream hierarchy**: `Operator` (base), `Modifier` (wraps inner), `Primitive` (leaf). Each has `frame(frame: DragFrame) → DragResult`, `name`, `tree_view()`, `overlay_vis()`.
* **DragSpecBuilder ergonomics (§8.2, §8.3)** — provide state-space helpers: `reinsert_at(list, from_idx, to_idx)`, `move_item(list, from_idx, to_idx)`, `swap_items(list, i, j)`, `insert_item(list, idx, item)`, `remove_item(list, idx)`; enable one-liner compositions like `d.closest(states).withFloating().whenFar(free).withSnapRadius(20)`
* **Interpolation engine defaults (§8.4)** — interpolate ALL props returned by `_dragology_get_interpolatable_props()` (position, rotation, scale, color, opacity, path data, stroke width, etc.), not just dragged element; non-numeric props (colors, paths) use upstream lerp logic ported to GDScript
* **Visualizers per operator (§8.3, Fig 3)** — every operator implements `tree_view()` (spec tree node) and `overlay_vis()` (drop zones, pointer-target distances, active branch highlights) for Beckett/editor debug panels
* **Spatial ambiguity detection (§9)** — `interpolation_engine` / `sync_layer` must detect coincident bounds in drop state; raise error with actionable message (element IDs, positions)
* **State immutability discipline** — render function receives deep-cloned state; use `duplicate(true)` or `structuredClone()` equivalent; never mutate input state (GDScript dicts are reference types)

### Patterns to avoid

* Do NOT use React-style `key` — use `id` attribute on elements (upstream gotcha #2)
* Do NOT put speculative trees in SceneTree (no `_ready`, no physics process, no notification overhead)
* Do NOT mutate state passed to render function — deep-clone or use immutable patterns (GDScript dicts are reference types)
* Do NOT use `x`/`y` for positioning — always `transform` (Transform2D)

### Configuration

* Addon metadata in `plugin.cfg` (name, version, author, script = `plugin.gd`)
* `plugin.gd` registers: element classes, spec builder globals, renderer autoload (if needed)

### Migration steps

N/A (greenfield addon)

## Verification

- [ ] `godot --headless --path . --editor --quit` loads without errors (plugin registers)
- [ ] **Switch** example runs headless: knob interpolates between two states via `d.between`
- [ ] **Three-Way Switch** example: knob moves in triangle via `d.between` with three states
- [ ] **Reorderable List** example: `d.closest(...).withFloating()` produces smooth reorder preview
- [ ] **Slider** example: `d.vary` with constraint drives continuous parameter
- [ ] **Rotary Dial** example: `d.vary` on angle parameter works inside rotated group
- [ ] **Timeline** example: `d.closest([d.vary(...)])` + `withBranchTransition` combines discrete track switching + continuous position
- [ ] Custom Godot Node/Scene implementing `_dragology_get_interpolatable_props`, `_dragology_get_bounds`, `_dragology_interpolate_props` participates in interpolation & measurement correctly (dedicated test scene)
- [ ] Beckett MCP: screenshot regression on 6 examples (no visual diff vs baseline)
- [ ] **Debug visualizers**: each operator's `tree_view()` and `overlay_vis()` render correctly in debug panel (spec tree, drop zones, active branch highlights — matches paper Fig 3)
- [ ] Performance spot-check: 100-state reorderable list init <500ms, frame <16ms (headless)

## Pros and Cons of the Options

### Option A: Data IR + immediate-mode `_draw()`

* Good, because speculative renders are pure data — cheapest possible, no Node overhead
* Good, because interpolation engine works on plain structs, simplest to implement
* Bad, because hit-testing, bounds measurement, text layout, image sizing must be reimplemented
* Bad, because Godot-native extensions (physics, Control, scenes) require a second integration layer
* Neutral, because deviates from upstream's tree-based model

### Option B: SceneTree mirror

* Good, because hit-testing & measurement are free (Godot native)
* Bad, because speculative rendering requires building full detached Node trees every frame — prohibitively expensive
* Bad, because Node lifecycle (`_ready`, notifications) must be suppressed manually
* Neutral, because conceptually closest to "real Godot" but practically broken for speculation

### Option C: Hybrid (dual representation)

* Good, because speculative path stays cheap; display path gets native features
* Bad, because two render pipelines must be kept in sync (element correspondence, attribute parity)
* Bad, because highest engineering effort; every feature implemented twice
* Neutral, because common in game engines but overkill for this scope

### Option D: Single custom node element model with component protocol (SELECTED)

* Good, because single element model for both speculation and display
* Good, because custom Godot Nodes/Scenes are first-class via protocol (interpolate, measure)
* Good, because Godot-native extensions compose naturally
* Bad, because speculative Node trees need careful pooling & lifecycle discipline
* Bad, because protocol surface must be implemented correctly by all custom elements
* Neutral, because intentional deviation from upstream's opaque component model (documented here)

## More Information

* **Upstream paper**: `docs/papers/D2.pdf` (Declarative Dragging, UIST '26) — §3, §4, §5, §6, §9, Appendix A (types), Appendix B (demos), Appendix D (study examples)
* **Upstream AGENTS.md**: `../dragology/docs/AGENTS.md` — core concepts, drag specs, gotchas
* **Upstream operator table**: Paper Figure 4 (primitives, combinators, modifiers)
* **Upstream core types**: Paper Figure 5 (Draggable, DragBehavior, DragFrame, DragResult, DragSpec, DragInitContext)
* **Deviation rationale**: Upstream treats React components as opaque (§5, AGENTS.md §React Components Inside a Draggable). This addon makes custom elements *transparent* via protocol — enables Godot-native composition while keeping the same mental model.
* **Revisit triggers**: If speculative init cost >2s for typical demos, revisit pooling/architecture. If protocol surface proves too burdensome, consider optional fallback (opaque mode). When Godot-specific extensions (physics, 3D, multiplayer) are designed, they may require protocol extensions.

## Design Implications from Paper (Future Work / Phase 2+)

* **State construction friction (§8.3, §9)** — biggest adoption barrier. Future: port Immer `produce` pattern + `amb` nondeterministic choice operator to GDScript for declarative state-set generation
* **Niche: animating abstractions (§8.6)** — add 1-2 math/logic structure examples (e.g., Twisted Trees order-preserving map, Animate Algebra expression rewriting) beyond UI widgets
* **Limitations (§9)** — no velocity/path-dependent effects; single touch only; spatial ambiguity errors. Phase 2+ may add `dragologyOnDrag` velocity/path args, multi-touch, Prolog-style relational state spec
* **Beyond SVG (§9)** — Godot's SceneTree + CanvasItem satisfies D2's three requirements; 3D (Viewport/World3D) is a natural extension path
* **Agent-assisted development (§6.1, Appendix C)** — upstream's AGENTS.md + one-shot agent eval (80% success vs 0-40% for others) validates our Beckett MCP workflow; keep AGENTS.md in sync for agent onboarding
