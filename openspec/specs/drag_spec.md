# Spec: DragSpec AST & Builder (d.* API)

**Status**: Active
**Related**: `drag_element.md`, ADR-0001
**Upstream**: `DragSpec.tsx` (d.* builder), `op/index.tsx` (Operator base), `op/Modifier`, `ops/*.tsx`

---

## Purpose

Define the `DragSpec` abstract syntax tree (AST) and the `DragSpecBuilder` (d.* API) that developers use to declare drag behaviors. Each node in the AST maps to an operator (primitive, combinator, or modifier).

---

## Core Types

### `DragSpec` (extends `RefCounted`)

```gdscript
class_name DragSpec

enum Type {
    FIXED,           # d.fixed(state)
    VARY,            # d.vary(state, params, opts)
    CLOSEST,         # d.closest(specs, opts)
    BETWEEN,         # d.between(specs, opts)
    DROP_TARGET,     # d.dropTarget(target_id, state)
    SWITCH_TO_STATE_AND_FOLLOW,  # d.switchToStateAndFollow(state, id, spec?)
}

var type: Type
var state: Dictionary = {}          # For FIXED, VARY starting state
var params: Array = []             # For VARY: param paths
var vary_opts: Dictionary = {}     # For VARY: constraint, etc.
var specs: Array[DragSpec] = []    # For CLOSEST, BETWEEN: child specs
var opts: Dictionary = {}          # Operator-specific options
var inner: DragSpec = null         # For modifiers: wrapped spec
var modifier: String = ""          # For modifiers: modifier name
var modifier_args: Dictionary = {} # For modifiers: modifier arguments

# Modifiers (chainable)
var floating: bool = false
var floating_opts: Dictionary = {}
var when_far: DragSpec = null
var when_far_opts: Dictionary = {}
var snap_radius: float = -1.0
var drop_transition: String = ""   # "elastic-out", "cubic-out", ms, or easing
var branch_transition: float = -1.0  # ms, -1 = none
var on_drop: Callable = null
var during: Callable = null
var overlay: Callable = null
var with_chaining: bool = false
```

### `DragInitContext` (extends `RefCounted`)

```gdscript
class_name DragInitContext

var draggable: Callable           # Render function: (state) -> DragElement
var dragged_path: String          # Path to dragged element
var dragged_id: String = ""       # ID of dragged element
var anchor_pos: Vector2           # Grab position relative to element
var pointer_start: Vector2        # Pointer position at drag start
var start_state: Dictionary       # Model state at drag start
```

### `DragFrame` (extends `RefCounted`)

```gdscript
class_name DragFrame
var pointer: Vector2 = Vector2.ZERO
```

### `DragResult` (extends `RefCounted`)

```gdscript
class_name DragResult
var preview: DragElement           # Rendered preview tree
var drop_state: Dictionary = {}    # State to transition to on drop
var gap: float = 0.0              # Pointer-target distance
var active_path: String = ""      # Which branch is driving (for animation)
```

---

## DragSpecBuilder (`d.*` API)

```gdscript
class_name DragSpecBuilder

# Primitives
static func fixed(state: Dictionary) -> DragSpec:
    var spec = DragSpec.new()
    spec.type = DragSpec.Type.FIXED
    spec.state = state.duplicate(true)
    return spec

static func vary(state: Dictionary, params: Array, opts: Dictionary = {}) -> DragSpec:
    var spec = DragSpec.new()
    spec.type = DragSpec.Type.VARY
    spec.state = state.duplicate(true)
    spec.params = params.duplicate(true)
    spec.vary_opts = opts.duplicate(true)
    return spec

static func closest(specs: Array[DragSpec], opts: Dictionary = {}) -> DragSpec:
    var spec = DragSpec.new()
    spec.type = DragSpec.Type.CLOSEST
    spec.specs = specs.duplicate()
    spec.opts = opts.duplicate(true)
    return spec

static func between(specs: Array[DragSpec], opts: Dictionary = {}) -> DragSpec:
    var spec = DragSpec.new()
    spec.type = DragSpec.Type.BETWEEN
    spec.specs = specs.duplicate()
    spec.opts = opts.duplicate(true)
    return spec

static func drop_target(target_id: String, state: Dictionary) -> DragSpec:
    var spec = DragSpec.new()
    spec.type = DragSpec.Type.DROP_TARGET
    spec.opts["target_id"] = target_id
    spec.state = state.duplicate(true)
    return spec

static func switch_to_state_and_follow(state: Dictionary, id: String, spec: DragSpec = null) -> DragSpec:
    var spec_result = DragSpec.new()
    spec_result.type = DragSpec.Type.SWITCH_TO_STATE_AND_FOLLOW
    spec_result.state = state.duplicate(true)
    spec_result.opts["id"] = id
    if spec:
        spec_result.opts["follow_spec"] = spec
    return spec_result

# Combinators (chainable on DragSpec)
# spec.when_far(bg_spec, opts) -> DragSpec
# spec.with_floating(opts) -> DragSpec
# spec.with_snap_radius(radius, opts) -> DragSpec
# spec.on_drop(func) -> DragSpec
# spec.during(func) -> DragSpec
# spec.with_overlay(func) -> DragSpec
# spec.with_branch_transition(ms) -> DragSpec
# spec.with_drop_transition(mode) -> DragSpec
# spec.with_chaining() -> DragSpec
```

---

## Operator Base Classes

### `Operator` (base class)

```gdscript
class_name Operator
extends RefCounted

var name: String = "operator"
var ctx: DragInitContext = null

func _init(ctx: DragInitContext, args = null) -> void:
    self.ctx = ctx

func frame(frame: DragFrame) -> DragResult:
    push_error("Operator.frame not implemented")
    return null

func tree_view(props: Dictionary) -> Dictionary:
    # Returns node descriptor for spec tree debug view
    return { "type": "box", "label": name, "children": [] }

func overlay_vis(props: Dictionary) -> Array:
    # Returns array of SVG-like marks for overlay debug view
    return []
```

### `Modifier` (extends `Operator`)

```gdscript
class_name Modifier
extends Operator

var inner: Operator = null

func _init(ctx: DragInitContext, inner_op: Operator, args = null) -> void:
    super._init(ctx, args)
    self.inner = inner_op

func frame(frame: DragFrame) -> DragResult:
    return inner.run(frame)  # Default: pass through

func tree_view(props: Dictionary) -> Dictionary:
    var result = super.tree_view(props)
    result["children"] = [inner.tree_view(props)]
    return result
```

### `Primitive` (extends `Operator`)

```gdscript
class_name Primitive
extends Operator
# Leaf operators that compute results directly
```

---

## DragSpecToBehavior Compiler

```gdscript
func drag_spec_to_behavior(spec: DragSpec, ctx: DragInitContext) -> Operator:
    match spec.type:
        DragSpec.Type.FIXED:
            return FixedOp.new(ctx, spec.state)
        DragSpec.Type.VARY:
            return VaryOp.new(ctx, spec.state, spec.params, spec.vary_opts)
        DragSpec.Type.CLOSEST:
            return ClosestOp.new(ctx, spec.specs, spec.opts)
        DragSpec.Type.BETWEEN:
            return BetweenOp.new(ctx, spec.specs, spec.opts)
        DragSpec.Type.DROP_TARGET:
            return DropTargetOp.new(ctx, spec.opts["target_id"], spec.state)
        DragSpec.Type.SWITCH_TO_STATE_AND_FOLLOW:
            return SwitchToStateAndFollowOp.new(ctx, spec.state, spec.opts["id"], spec.opts.get("follow_spec"))

    # Apply modifiers
    var result: Operator = ...  # from above
    if spec.floating:
        result = WithFloatingOp.new(ctx, result, spec.floating_opts)
    if spec.when_far:
        result = WhenFarOp.new(ctx, result, drag_spec_to_behavior(spec.when_far, ctx), spec.when_far_opts)
    if spec.snap_radius >= 0:
        result = WithSnapRadiusOp.new(ctx, result, spec.snap_radius)
    if spec.drop_transition != "":
        result = WithDropTransitionOp.new(ctx, result, spec.drop_transition)
    if spec.branch_transition >= 0:
        result = WithBranchTransitionOp.new(ctx, result, spec.branch_transition)
    if spec.on_drop:
        result = OnDropOp.new(ctx, result, spec.on_drop)
    if spec.during:
        result = DuringOp.new(ctx, result, spec.during)
    if spec.overlay:
        result = WithOverlayOp.new(ctx, result, spec.overlay)
    if spec.with_chaining:
        result = WithChainingOp.new(ctx, result)

    return result
```

---

## Modifier Chain Methods (on DragSpec)

```gdscript
# In drag_spec.gd
func with_floating(opts: Dictionary = {}) -> DragSpec:
    self.floating = true
    self.floating_opts = opts
    return self

func when_far(bg_spec: DragSpec, opts: Dictionary = {}) -> DragSpec:
    self.when_far = bg_spec
    self.when_far_opts = opts
    return self

func with_snap_radius(radius: float, opts: Dictionary = {}) -> DragSpec:
    self.snap_radius = radius
    self.opts.merge(opts)
    return self

func on_drop(func: Callable) -> DragSpec:
    self.on_drop = func
    return self

func during(func: Callable) -> DragSpec:
    self.during = func
    return self

func with_overlay(func: Callable) -> DragSpec:
    self.overlay = func
    return self

func with_branch_transition(ms: float) -> DragSpec:
    self.branch_transition = ms
    return self

func with_drop_transition(mode: String) -> DragSpec:
    self.drop_transition = mode
    return self

func with_chaining() -> DragSpec:
    self.with_chaining = true
    return self
```

---

## Verification Criteria

- [ ] `DragSpec` instantiates with all type variants
- [ ] `DragSpecBuilder.fixed(state)` returns valid DragSpec
- [ ] `DragSpecBuilder.vary(state, params, opts)` returns valid DragSpec
- [ ] `DragSpecBuilder.closest(specs)` returns valid DragSpec
- [ ] `DragSpecBuilder.between(specs)` returns valid DragSpec
- [ ] Modifier chain methods return self for chaining
- [ ] `drag_spec_to_behavior()` compiles each primitive correctly
- [ ] `drag_spec_to_behavior()` applies modifiers in correct order
- [ ] `DragFrame` and `DragResult` store/retrieve data correctly
- [ ] `DragInitContext` captures all required fields (draggable, dragged_path, dragged_id, anchor_pos, pointer_start, start_state)
- [ ] `Operator` base class has `frame()`, `tree_view()`, `overlay_vis()` methods
- [ ] `Modifier` wraps inner operator and delegates `frame()` by default
- [ ] `Primitive` extends `Operator` without inner delegation

## Requirements

### Requirement: DragFrame carries host-aware pointer context
The system SHALL allow `DragFrame` to provide host-aware pointer context while preserving `pointer` as a Vector2 in the host drag coordinate space.

#### Scenario: Existing pointer consumers remain compatible
- **WHEN** an existing operator or test reads `frame.pointer`
- **THEN** it receives a Vector2 pointer value with the same coordinate semantics as before for that host

#### Scenario: Host can attach additional pointer context
- **WHEN** a host constructs a drag frame with additional pointer metadata
- **THEN** the frame exposes that metadata without changing existing pointer-based operator behavior

### Requirement: DragInitContext carries host-aware drag start context
The system SHALL allow `DragInitContext` to provide host-aware drag start context while preserving existing `pointer_start`, `anchor_pos`, and `start_state` fields.

#### Scenario: Existing init context consumers remain compatible
- **WHEN** existing code reads `pointer_start`, `anchor_pos`, or `start_state` from `DragInitContext`
- **THEN** those fields remain available with the same meaning as before

#### Scenario: Host-specific context is available
- **WHEN** a Node2D or Control host initializes a drag session
- **THEN** the init context can carry host-specific mapping information needed by the host/session without requiring operator forks
