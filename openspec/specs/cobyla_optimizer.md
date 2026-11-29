# Spec: COBYLA Optimizer (for d.vary)

**Status**: Active  
**Related**: `primitives.md` (VaryOp), ADR-0001  
**Upstream**: `src/math/cobyla.js` (extracted from JSXGraph), `src/math/optimization.ts`

---

## Purpose

Port the COBYLA (Constrained Optimization BY Linear Approximation) nonlinear optimizer from upstream's `cobyla.js` to GDScript. Used by `VaryOp` to continuously adjust numeric parameters, minimizing pointer-to-element distance subject to constraints.

---

## Algorithm

COBYLA (Powell, 1994) is a derivative-free optimization method for constrained problems. It builds a linear approximation of the objective and constraints, solves a trust-region subproblem, and iteratively refines.

### Key Characteristics
- **Derivative-free**: No gradient computation needed
- **Handles constraints**: Inequality constraints via linear approximation
- **Trust region**: Adaptive step size
- **Robust**: Works well for 1-2 parameter problems (typical for Dragology)

---

## API

### `COBYLA` (extends `RefCounted`)

```gdscript
class_name COBYLA

## Configuration
var rho_begin: float = 0.5      # Initial trust region radius
var rho_end: float = 1e-6      # Final trust region radius
var max_iterations: int = 1000  # Safety limit
var _n: int = 0                 # Number of variables
var _m: int = 0                 # Number of constraints

## Core Methods

func optimize(
    x0: PackedFloat64Array,       # Initial point (params)
    objective: Callable,          # func(x: PackedFloat64Array) -> float
    constraints: Array[Callable],  # Array of func(x) -> float (<= 0 means satisfied)
    bounds: Array = []            # Optional: [[lower, upper], ...] per variable
) -> Dictionary:
    """Minimize objective(x) subject to constraints(x) <= 0.
    Returns: { "x": PackedFloat64Array, "f": float, "iterations": int, "converged": bool }
    """
    # 1. Initialize simplex
    # 2. Iterative: build linear approximations, solve subproblem, update
    # 3. Converge when rho < rho_end
    pass  # Implementation: port from cobyla.js

func _build_simplex(x0: PackedFloat64Array) -> Array[PackedFloat64Array]:
    """Construct initial simplex around x0."""
    pass

func _solve_subproblem(...) -> PackedFloat64Array:
    """Solve linear approximation subproblem within trust region."""
    pass

func _update_rho(rho: float, improvement: bool) -> float:
    """Adapt trust region radius."""
    pass
```

---

## Constraint Helpers

```gdscript
# Constraint builders (return Callable: func(x) -> float, <= 0 means satisfied)

static func in_order(values: Array) -> Callable:
    """Ensure values are in ascending order: v[0] <= v[1] <= ... <= v[n]"""
    # Returns constraint: for each adjacent pair, values[i] - values[i+1] <= 0
    pass

static func less_than(a, b) -> Callable:
    """a < b  →  a - b <= 0 (with small epsilon)"""
    pass

static func more_than(a, b) -> Callable:
    """a > b  →  b - a <= 0"""
    pass

static func equal(a, b) -> Callable:
    """a == b  →  abs(a - b) <= epsilon"""
    pass

static func and_constraints(constraints: Array[Callable]) -> Callable:
    """Combine multiple constraints: all must be satisfied"""
    pass
```

---

## Param Path Resolution

Upstream uses `param("nodes", key, "x")` → `state.nodes[key].x`. In GDScript:

```gdscript
# Param specification as Array of path segments
# e.g., ["nodes", "node_1", "x"]  →  state["nodes"]["node_1"]["x"]

static func resolve_param(state: Dictionary, path: Array) -> float:
    var current = state
    for segment in path:
        if current is Dictionary and current.has(segment):
            current = current[segment]
        elif current is Array and segment is int:
            current = current[segment]
        else:
            push_error("Cannot resolve param path: " + str(path))
            return 0.0
    return float(current)

static func set_param(state: Dictionary, path: Array, value: float) -> void:
    var current = state
    for i in range(path.size() - 1):
        var segment = path[i]
        if current is Dictionary:
            if not current.has(segment):
                current[segment] = {}
            current = current[segment]
        elif current is Array:
            current = current[segment]
    var last = path[-1]
    if current is Dictionary:
        current[last] = value
    elif current is Array:
        current[last] = value
```

---

## Integration with VaryOp

```gdscript
# In VaryOp.frame():
func frame(frame: DragFrame) -> DragResult:
    var params = _params  # Array of param paths (Array[String])
    var x0 = PackedFloat64Array()
    for p in params:
        x0.append(COBYLA.resolve_param(_state, p))
    
    var objective = func(x: PackedFloat64Array) -> float:
        var trial_state = _state.duplicate(true)
        for i in range(params.size()):
            COBYLA.set_param(trial_state, params[i], x[i])
        var preview = ctx.draggable.call(trial_state)
        var elem = _find_element_by_id(preview, ctx.dragged_id)
        if elem:
            return frame.pointer.distance_to(elem.global_transform.origin)
        return INF
    
    var constraints = []
    if _opts.has("constraint"):
        var constraint_func = _opts["constraint"]
        constraints.append(func(x):
            var trial_state = _state.duplicate(true)
            for i in range(params.size()):
                COBYLA.set_param(trial_state, params[i], x[i])
            return constraint_func.call(trial_state)
        )
    
    var result = _optimizer.optimize(x0, objective, constraints)
    
    var optimized_state = _state.duplicate(true)
    for i in range(params.size()):
        COBYLA.set_param(optimized_state, params[i], result.x[i])
    
    var preview = ctx.draggable.call(optimized_state)
    var drag_result = DragResult.new()
    drag_result.preview = preview
    drag_result.drop_state = optimized_state
    drag_result.gap = result.f
    drag_result.active_path = "vary"
    return drag_result
```

---

## Verification Criteria

- [ ] COBYLA converges for simple linear objective (e.g., minimize x^2)
- [ ] COBYLA respects inequality constraints (inOrder, lessThan, etc.)
- [ ] VaryOp with single param produces smooth continuous drag
- [ ] VaryOp with 2 params produces 2D continuous drag
- [ ] Constraint violation is reported (not silent failure)
- [ ] Optimizer terminates within max_iterations
- [ ] Param path resolution works for nested state (e.g., ["nodes", "key", "x"])
- [ ] Param path resolution works for array state (e.g., ["items", 0, "pos"])