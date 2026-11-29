# Spec: Modifier Operators

**Status**: Active  
**Related**: `drag_spec.md`, `primitives.md`, `combinators.md`, ADR-0001  
**Upstream**: `ops/withFloating.tsx`, `ops/withSnapRadius.tsx`, `ops/onDrop.tsx`, `ops/during.tsx`, `ops/withOverlay.tsx`, `ops/withBranchTransition.tsx`, `ops/withDropTransition.tsx`, `ops/withChaining.tsx`, `ops/reactTo.tsx`, `ops/changeFrame.tsx`, `ops/changeGap.tsx`, `ops/changeResult.tsx`, `ops/substate.tsx`, `ops/switchToStateAndFollow.tsx`, `ops/withInitContext.tsx`, `ops/withSnapRadius.tsx`

---

## Purpose

Fifteen modifier operators that wrap and transform other operators. Each extends `Modifier` (extends `Operator`).

---

## 1. `WithFloatingOp` (spec.withFloating)

```gdscript
class_name WithFloatingOp
extends Modifier

var _dragged_id: String

func _init(ctx, inner, opts) -> void:
    super._init(ctx, inner)
    self._dragged_id = ctx.dragged_id
    self.name = "withFloating"

func frame(frame: DragFrame) -> DragResult:
    var inner_result = inner.frame(frame)
    # Detach dragged element: make it follow pointer directly
    var preview = inner_result.preview
    var dragged_elem = _find_element_by_id(preview, _dragged_id)
    if dragged_elem:
        dragged_elem.transform.origin = frame.pointer  # Follow pointer
    # Other elements rearrange to preview closest drop
    var result = DragResult.new()
    result.preview = preview
    result.drop_state = inner_result.drop_state
    result.gap = inner_result.gap
    result.active_path = inner_result.active_path
    return result
```

---

## 2. `WithSnapRadiusOp` (spec.withSnapRadius)

```gdscript
class_name WithSnapRadiusOp
extends Modifier

var _radius: float

func _init(ctx, inner, radius) -> void:
    super._init(ctx, inner)
    self._radius = radius
    self.name = "withSnapRadius"

func frame(frame: DragFrame) -> DragResult:
    var inner_result = inner.frame(frame)
    if inner_result.gap > _radius:
        # Too far - don't snap, return inner result as-is
        return inner_result
    # Within radius - snap preview toward drop state
    var t = 1.0 - (inner_result.gap / _radius)
    # Blend preview toward drop state preview
    var drop_preview = ctx.draggable.call(inner_result.drop_state)
    var blended = InterpolationEngine.lerp_element(
        inner_result.preview, drop_preview, t, "a"
    )
    var result = DragResult.new()
    result.preview = blended
    result.drop_state = inner_result.drop_state
    result.gap = inner_result.gap
    result.active_path = inner_result.active_path
    return result
```

---

## 3. `OnDropOp` (spec.onDrop)

```gdscript
class_name OnDropOp
extends Modifier

var _func: Callable

func _init(ctx, inner, func_ref) -> void:
    super._init(ctx, inner)
    self._func = func_ref
    self.name = "onDrop"

func frame(frame: DragFrame) -> DragResult:
    var inner_result = inner.frame(frame)
    # Transform drop state on drop
    var transformed_state = _func.call(inner_result.drop_state)
    var result = DragResult.new()
    result.preview = inner_result.preview
    result.drop_state = transformed_state
    result.gap = inner_result.gap
    result.active_path = inner_result.active_path
    return result
```

---

## 4. `DuringOp` (spec.during)

```gdscript
class_name DuringOp
extends Modifier

var _func: Callable

func _init(ctx, inner, func_ref) -> void:
    super._init(ctx, inner)
    self._func = func_ref
    self.name = "during"

func frame(frame: DragFrame) -> DragResult:
    var inner_result = inner.frame(frame)
    # Transform preview state each frame
    var transformed_preview = _func.call(inner_result.preview, frame)
    var result = DragResult.new()
    result.preview = transformed_preview
    result.drop_state = inner_result.drop_state
    result.gap = inner_result.gap
    result.active_path = inner_result.active_path
    return result
```

---

## 5. `WithOverlayOp` (spec.withOverlay)

```gdscript
class_name WithOverlayOp
extends Modifier

var _overlay_func: Callable
var _last_frame: DragFrame = null

func _init(ctx, inner, overlay_func) -> void:
    super._init(ctx, inner)
    self._overlay_func = overlay_func
    self.name = "withOverlay"

func frame(frame: DragFrame) -> DragResult:
    _last_frame = frame
    var inner_result = inner.frame(frame)
    # Overlay is drawn separately in debug/visualizer
    # Store overlay data in result for SyncLayer to render
    var result = DragResult.new()
    result.preview = inner_result.preview
    result.drop_state = inner_result.drop_state
    result.gap = inner_result.gap
    result.active_path = inner_result.active_path
    # Overlay SVG/elements stored as metadata
    result.preview.props["_overlay"] = _overlay_func.call(frame.pointer)
    return result
```

---

## 6. `WithBranchTransitionOp` (spec.withBranchTransition)

```gdscript
class_name WithBranchTransitionOp
extends Modifier

var _duration_ms: float
var _previous_branch: String = ""
var _transition_start: float = 0.0

func _init(ctx, inner, duration_ms) -> void:
    super._init(ctx, inner)
    self._duration_ms = duration_ms
    self.name = "withBranchTransition"

func frame(frame: DragFrame) -> DragResult:
    var inner_result = inner.frame(frame)
    var current_branch = inner_result.active_path

    if current_branch != _previous_branch and _previous_branch != "":
        # Branch changed - start transition
        _transition_start = Time.get_ticks_msec()
    
    _previous_branch = current_branch

    # Compute transition progress
    var elapsed = Time.get_ticks_msec() - _transition_start
    var progress = min(1.0, elapsed / _duration_ms)

    # Store transition state in result for animation system
    var result = DragResult.new()
    result.preview = inner_result.preview
    result.drop_state = inner_result.drop_state
    result.gap = inner_result.gap
    result.active_path = inner_result.active_path
    result.preview.props["_branch_transition_progress"] = progress
    return result
```

---

## 7. `WithDropTransitionOp` (spec.withDropTransition)

```gdscript
class_name WithDropTransitionOp
extends Modifier

var _mode: String  # "elastic-out", "cubic-out", ms (number), or easing name

func _init(ctx, inner, mode) -> void:
    super._init(ctx, inner)
    self._mode = mode
    self.name = "withDropTransition"

func frame(frame: DragFrame) -> DragResult:
    var inner_result = inner.frame(frame)
    var result = DragResult.new()
    result.preview = inner_result.preview
    result.drop_state = inner_result.drop_state
    result.gap = inner_result.gap
    result.active_path = inner_result.active_path
    # Drop transition is applied by animation system on pointer release
    # Store mode for animation system
    result.preview.props["_drop_transition"] = _mode
    return result
```

---

## 8. `WithChainingOp` (spec.withChaining)

```gdscript
class_name WithChainingOp
extends Modifier

var _chained_state: Dictionary = {}
var _is_chained: bool = false

func _init(ctx, inner) -> void:
    super._init(ctx, inner)
    self.name = "withChaining"

func frame(frame: DragFrame) -> DragResult:
    var inner_result = inner.frame(frame)
    
    # Check if within snap radius of a drop target
    if inner_result.gap < 20.0 and not _is_chained:
        # Snap! Chain to this state
        _is_chained = true
        _chained_state = inner_result.drop_state.duplicate(true)
        # Re-evaluate with new state
        ctx.start_state = _chained_state
        var new_result = inner.frame(frame)
        new_result.active_path = inner_result.active_path + "/chained"
        return new_result
    
    var result = DragResult.new()
    result.preview = inner_result.preview
    result.drop_state = inner_result.drop_state
    result.gap = inner_result.gap
    result.active_path = inner_result.active_path
    return result
```

---

## 9-15. Additional Modifiers (Phase 2+)

| Modifier | Upstream Source | Description | Phase |
|---|---|---|---|
| `ReactToOp` | `ops/reactTo.tsx` | React to state changes mid-drag | Phase 2 |
| `ChangeFrameOp` | `ops/changeFrame.tsx` | Transform pointer frame | Phase 2 |
| `ChangeGapOp` | `ops/changeGap.tsx` | Transform gap value | Phase 2 |
| `ChangeResultOp` | `ops/changeResult.tsx` | Transform result | Phase 2 |
| `SubstateOp` | `ops/substate.tsx` | Substate extraction | Phase 2 |
| `WithInitContextOp` | `ops/withInitContext.tsx` | Initialize context | Phase 2 |
| `WithSnapRadiusOp` (variant) | `ops/withSnapRadius.tsx` | Snap radius with opts | Phase 2 |

---

## Verification Criteria

- [ ] `WithFloatingOp` detaches dragged element to follow pointer
- [ ] `WithSnapRadiusOp` snaps preview when within radius
- [ ] `OnDropOp` transforms drop state via provided function
- [ ] `DuringOp` transforms preview state each frame
- [ ] `WithOverlayOp` stores overlay data in result
- [ ] `WithBranchTransitionOp` detects branch changes and computes progress
- [ ] `WithDropTransitionOp` stores transition mode in result
- [ ] `WithChainingOp` chains to new state on snap
- [ ] Each modifier delegates to inner operator correctly
- [ ] Each modifier preserves active_path from inner result
- [ ] Modifiers compose (stack multiple modifiers on same spec)