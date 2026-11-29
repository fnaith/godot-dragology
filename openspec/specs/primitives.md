# Spec: Primitive Operators

**Status**: Active  
**Related**: `drag_spec.md`, `drag_element.md`, ADR-0001  
**Upstream**: `ops/fixed.tsx`, `ops/vary.tsx`, `ops/closest.tsx` (closest is combinator, see combinators.md), `ops/dropTarget.tsx`, `ops/switchToStateAndFollow.tsx`, `ops/during.tsx`

---

## Purpose

Six primitive operators that produce base drag behaviors. Each extends `Primitive` (extends `Operator`).

---

## 1. `FixedOp` (d.fixed / state as spec)

```gdscript
class_name FixedOp
extends Primitive

var _state: Dictionary

func _init(ctx: DragInitContext, state: Dictionary) -> void:
    super._init(ctx)
    self._state = state.duplicate(true)
    self.name = "fixed"

func frame(frame: DragFrame) -> DragResult:
    var preview = ctx.draggable.call(_state)  # Render at fixed state
    var result = DragResult.new()
    result.preview = preview
    result.drop_state = _state
    result.gap = _pointer_to_element_distance(frame.pointer, preview, ctx.dragged_id)
    result.active_path = "fixed"
    return result
```

---

## 2. `VaryOp` (d.vary)

```gdscript
class_name VaryOp
extends Primitive

var _state: Dictionary
var _params: Array  # Array of param paths (String or Array)
var _opts: Dictionary
var _optimizer: COBYLA  # Ported from math/cobyla.js
var _objective_func: Callable

func _init(ctx, state, params, opts) -> void:
    super._init(ctx)
    self._state = state.duplicate(true)
    self._params = params.duplicate(true)
    self._opts = opts.duplicate(true)
    self.name = "vary"
    # Set up COBYLA optimizer with constraint function
    _setup_optimizer()

func frame(frame: DragFrame) -> DragResult:
    # Objective: minimize distance between dragged element position and pointer
    # Starting from _state, vary params to minimize gap
    var optimized_state = _optimize(_state, frame.pointer)
    
    var preview = ctx.draggable.call(optimized_state)
    var result = DragResult.new()
    result.preview = preview
    result.drop_state = optimized_state
    result.gap = _pointer_to_element_distance(frame.pointer, preview, ctx.dragged_id)
    result.active_path = "vary"
    return result

func _optimize(start_state: Dictionary, pointer: Vector2) -> Dictionary:
    # COBYLA minimization
    # For each param, compute objective: distance(dragged_element_pos, pointer)
    # Apply constraints from _opts (inOrder, lessThan, moreThan, equal, and)
    pass  # Implementation: port cobyla.js

func _pointer_to_element_distance(pointer: Vector2, preview: DragElement, dragged_id: String) -> float:
    # Find dragged element in preview, get its global position, compute distance
    var element = _find_element_by_id(preview, dragged_id)
    if element:
        return pointer.distance_to(element.global_transform.origin)
    return INF
```

---

## 3. `ClosestOp` (d.closest)

```gdscript
class_name ClosestOp
extends Primitive

var _specs: Array[DragSpec]
var _opts: Dictionary
var _children: Array[Operator] = []
var _stickiness: float = 0.0  # Prefer current branch

func _init(ctx, specs, opts) -> void:
    super._init(ctx)
    self._specs = specs.duplicate()
    self._opts = opts.duplicate(true)
    for spec in specs:
        _children.append(drag_spec_to_behavior(spec, ctx))
    self.name = "closest"

func frame(frame: DragFrame) -> DragResult:
    var results: Array[DragResult] = []
    for child in _children:
        results.append(child.frame(frame))
    
    # Find closest (smallest gap), with stickiness preference
    var best_idx = _find_closest(results, _stickiness)
    var best = results[best_idx]
    best.active_path = str(best_idx)
    return best
```

---

## 4. `BetweenOp` (d.between)

```gdscript
class_name BetweenOp
extends Primitive

var _specs: Array[DragSpec]
var _opts: Dictionary
var _children: Array[Operator] = []

func _init(ctx, specs, opts) -> void:
    super._init(ctx)
    self._specs = specs.duplicate()
    self._opts = opts.duplicate(true)
    for spec in specs:
        _children.append(drag_spec_to_behavior(spec, ctx))
    self.name = "between"

func frame(frame: DragFrame) -> DragResult:
    var results: Array[DragResult] = []
    for child in _children:
        results.append(child.frame(frame))
    
    # Compute target positions from each result's dragged element
    var target_positions: Array[Vector2] = []
    for r in results:
        var elem = _find_element_by_id(r.preview, ctx.dragged_id)
        if elem:
            target_positions.append(elem.global_transform.origin)
    
    # Delaunay triangulation for pointer → barycentric weights
    var weights = _compute_delaunay_weights(frame.pointer, target_positions)
    
    # Weighted interpolation of preview views
    var layered_items: Array[LayeredDragElements] = []
    for r in results:
        layered_items.append(_layer(r.preview))
    
    var interpolated = InterpolationEngine.lerp_layered_weighted(layered_items, weights)
    
    # Build preview from interpolated layers
    var preview = _unlayer(interpolated)
    
    var result = DragResult.new()
    result.preview = preview
    result.drop_state = results[_nearest_index(weights)].drop_state
    result.gap = _min_gap(results)
    result.active_path = "between"
    return result
```

---

## 5. `DropTargetOp` (d.dropTarget)

```gdscript
class_name DropTargetOp
extends Primitive

var _target_id: String
var _state: Dictionary

func _init(ctx, target_id: String, state: Dictionary) -> void:
    super._init(ctx)
    self._target_id = target_id
    self._state = state.duplicate(true)
    self.name = "dropTarget"

func frame(frame: DragFrame) -> DragResult:
    # Check if pointer is over target element
    var target_element = _find_element_by_id(ctx.draggable.call(ctx.start_state), _target_id)
    if target_element:
        var bounds = target_element._dragology_get_bounds()
        var global_bounds = _transform_bounds(bounds, target_element.global_transform)
        if global_bounds.has_point(frame.pointer):
            var result = DragResult.new()
            result.preview = ctx.draggable.call(_state)
            result.drop_state = _state
            result.gap = 0.0
            result.active_path = "dropTarget"
            return result
    
    # Not over target - return current state as preview
    var result = DragResult.new()
    result.preview = ctx.draggable.call(ctx.start_state)
    result.drop_state = ctx.start_state
    result.gap = INF
    return result
```

---

## 6. `SwitchToStateAndFollowOp` (d.switchToStateAndFollow)

```gdscript
class_name SwitchToStateAndFollowOp
extends Primitive

var _state: Dictionary
var _follow_id: String
var _follow_spec: DragSpec = null
var _switched: bool = false

func _init(ctx, state, follow_id, follow_spec = null) -> void:
    super._init(ctx)
    self._state = state.duplicate(true)
    self._follow_id = follow_id
    self._follow_spec = follow_spec
    self.name = "switchToStateAndFollow"

func frame(frame: DragFrame) -> DragResult:
    if not _switched:
        # First frame: switch to new state, follow new element
        _switched = true
        ctx.start_state = _state.duplicate(true)
        ctx.dragged_id = _follow_id
        # Re-evaluate drag spec for new element
        if _follow_spec:
            var new_op = drag_spec_to_behavior(_follow_spec, ctx)
            return new_op.frame(frame)
    
    # Subsequent frames: use follow spec
    if _follow_spec:
        var op = drag_spec_to_behavior(_follow_spec, ctx)
        return op.frame(frame)
    
    # Fallback
    var result = DragResult.new()
    result.preview = ctx.draggable.call(ctx.start_state)
    result.drop_state = ctx.start_state
    result.gap = INF
    return result
```

---

## Verification Criteria

- [ ] `FixedOp.frame()` returns preview at fixed state with correct gap
- [ ] `VaryOp.frame()` optimizes params to minimize pointer distance
- [ ] `VaryOp` respects constraints (inOrder, lessThan, moreThan, equal, and)
- [ ] `ClosestOp.frame()` returns result with smallest gap
- [ ] `ClosestOp` stickiness prefers current branch when gaps are close
- [ ] `BetweenOp.frame()` interpolates between 2 states smoothly
- [ ] `BetweenOp.frame()` with 3 states uses Delaunay triangulation for weights
- [ ] `DropTargetOp.frame()` transitions when pointer over target element
- [ ] `SwitchToStateAndFollowOp` switches state and follows new element on first frame
- [ ] All primitives implement `tree_view()` and `overlay_vis()` for debug
- [ ] COBYLA optimizer converges for typical 1-2 parameter drags