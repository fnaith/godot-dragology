# Spec: Interpolation Engine

**Status**: Active  
**Related**: `drag_element.md`, `speculative_renderer.md`, `builtin_elements.md`, ADR-0001  
**Upstream**: `svgx/lerp.tsx` (lerpSvgx, lerpLayered, lerpLayeredWeighted), `svgx/transform.ts` (lerpTransformString)

---

## Purpose

Interpolates between two or more `LayeredDragElements` by matching elements via ID. Handles transform, color, path, points, and arbitrary prop interpolation. Mirrors upstream `lerpViews`/`lerpLayered`/`lerpLayeredWeighted`.

---

## Core API

### `InterpolationEngine`

```gdscript
class_name InterpolationEngine

## Binary Interpolation (2 states)
static func lerp_layered(
    a: LayeredDragElements,
    b: LayeredDragElements,
    t: float,
    unblended_from: String = "a"  # "a" or "b"
) -> LayeredDragElements:
    """Interpolate between two layered element trees by ID.
    - Elements present in both: interpolate props
    - Elements only in A: fade out (opacity *= (1-t))
    - Elements only in B: fade in (opacity *= t)
    - Emerging elements: synthetic injection (see upstream augmentWithEmerging)
    """
    var result = LayeredDragElements.new()
    var all_keys = _union_keys(a.by_id, b.by_id)

    for key in all_keys:
        var a_val = a.by_id.get(key, null)
        var b_val = b.by_id.get(key, null)

        if a_val and b_val:
            var lerped = lerp_element(a_val.element, b_val.element, t, unblended_from)
            var layer = Layer.new()
            layer.element = lerped
            layer.stacking_path = b_val.stacking_path if unblended_from == "b" else a_val.stacking_path
            result.by_id[key] = layer
        elif a_val:
            var faded = fade_element(a_val.element, 1.0 - t)
            if faded:
                var layer = Layer.new()
                layer.element = faded
                layer.stacking_path = a_val.stacking_path
                result.by_id[key] = layer
        elif b_val:
            var faded = fade_element(b_val.element, t)
            if faded:
                var layer = Layer.new()
                layer.element = faded
                layer.stacking_path = b_val.stacking_path
                result.by_id[key] = layer

    # Merge descendents
    result.descendents = _merge_descendents(a.descendents, b.descendents)
    return result

## Weighted Interpolation (N states, for d.between with Delaunay)
static func lerp_layered_weighted(
    items: Array[LayeredDragElements],
    weights: Dictionary  # { index: float }
) -> LayeredDragElements:
    """Fold pairwise: acc = lerp(acc, next, next_w / (acc_w + next_w)).
    Nearest state (heaviest weight) supplies unblended props."""
    pass  # Implementation detail - mirror upstream lerpLayeredWeighted
```

### Element-Level Interpolation

```gdscript
static func lerp_element(
    a: DragElement,
    b: DragElement,
    t: float,
    unblended_from: String = "a"
) -> DragElement:
    """Interpolate two DragElements by type and props.
    - Same type: interpolate props + children
    - Different type: error (upstream throws)
    - Component elements: lerp props via _dragology_interpolate_props protocol
    """
    # Type check
    if a.get_class() != b.get_class():
        push_error("Cannot lerp between different element types: %s vs %s" % [a.get_class(), b.get_class()])
        return a

    # Component elements (custom nodes)
    if a is CustomElementWrapper:
        return _lerp_component_element(a, b, t, unblended_from)

    # Clone a as base
    var result = a._clone()
    result.id = a.id

    # Lerp transform (upstream lerpTransformString logic)
    result.transform = _lerp_transform_string(a.transform, b.transform, t)

    # Lerp props
    var all_keys = _union_keys(a.props, b.props)
    for key in all_keys:
        if key in ["children", "transform"]:
            continue
        if key.begins_with("data-") or key.begins_with("dragology") or key.begins_with("on"):
            # Not blended - take from unblended side
            if unblended_from == "b":
                result.props[key] = b.props.get(key)
            else:
                result.props[key] = a.props.get(key)
            continue

        var val_a = a.props.get(key)
        var val_b = b.props.get(key)
        result.props[key] = _lerp_value(key, val_a, val_b, t)

    # Lerp children recursively
    # (Pair children by id/slot, interpolate or fade)
    result.children = _lerp_children(a.children, b.children, t, unblended_from)

    return result
```

### Value Interpolation (`_lerp_value`)

```gdscript
static func _lerp_value(key: String, val_a, val_b, t: float):
    # Numbers
    if val_a is float and val_b is float:
        return lerpf(val_a, val_b, t)
    if val_a is int and val_b is int:
        return lerpf(float(val_a), float(val_b), t)

    # Colors
    if val_a is Color and val_b is Color:
        return val_a.lerp(val_b, t)  # Note: sRGB linear, upstream uses Lab

    # Vectors
    if val_a is Vector2 and val_b is Vector2:
        return val_a.lerp(val_b, t)

    # Strings (numeric)
    if val_a is String and val_b is String:
        var num_a = val_a.to_float()
        var num_b = val_b.to_float()
        if not is_nan(num_a) and not is_nan(num_b):
            return str(lerpf(num_a, num_b, t))

    # Equal values
    if val_a == val_b:
        return val_a

    # Default: take from side A (unblended)
    return val_a
```

### Transform Interpolation (`_lerp_transform_string`)

Mirrors upstream `lerpTransformString()`:
1. Parse both transforms to arrays of `{type, args}`
2. Collapse successive translations
3. Handle empty transforms (treat as translate(0,0))
4. Handle scale normalization (pad identity scale)
5. Lerp each component (translate x/y, rotate degrees with shortest path, scale x/y)
6. Serialize back to string

```gdscript
static func _lerp_transform_string(a: Transform2D, b: Transform2D, t: float) -> Transform2D:
    # Decompose to components
    var a_rot = a.get_rotation()
    var b_rot = b.get_rotation()
    var a_scale = a.get_scale()
    var b_scale = b.get_scale()
    var a_pos = a.origin
    var b_pos = b.origin

    # Lerp each component
    var interp_rot = _lerp_angle(a_rot, b_rot, t)  # shortest path
    var interp_scale = a_scale.lerp(b_scale, t)
    var interp_pos = a_pos.lerp(b_pos, t)

    return Transform2D(interp_rot, interp_pos).scaled(interp_scale)

static func _lerp_angle(a: float, b: float, t: float) -> float:
    var delta = fmod(b - a, TAU)
    if delta > PI: delta -= TAU
    if delta < -PI: delta += TAU
    return a + delta * t
```

### Fade Element

```gdscript
static func fade_element(element: DragElement, factor: float) -> DragElement:
    """Clone element with opacity scaled by factor. Returns null if below threshold."""
    if element is CustomElementWrapper:
        return element if factor >= 0.5 else null  # Components don't fade
    var opacity = (element.props.get("opacity", 1.0)) * factor
    if opacity <= 0.001:
        return null
    var result = element._clone()
    result.props["opacity"] = opacity
    return result
```

### Emerging Elements (Augment)

```gdscript
static func augment_with_emerging(
    target: LayeredDragElements,
    source: LayeredDragElements,
    origins: LayeredDragElements
) -> void:
    """For elements in source missing from target, inject synthetic 'before' version
    using origin element from origins. Mirrors upstream augmentWithEmerging()."""
    for key in source.by_id:
        if not target.by_id.has(key):
            var layer = source.by_id[key]
            var emerge_from = layer.element.props.get("dragologyEmergeFrom", "")
            if emerge_from != "" and origins.by_id.has(emerge_from):
                var origin_layer = origins.by_id[emerge_from]
                var synthetic = _create_synthetic_before(layer.element, origin_layer.element)
                target.by_id[key] = Layer.new(synthetic, layer.stacking_path)
```

---

## Color Interpolation Note

Upstream uses `interpolateLab` (perceptually uniform). Godot `Color.lerp()` uses sRGB linear. Difference is minor for most use cases. Phase 1 uses `Color.lerp()`. Phase 5 may add Lab interpolation if visual regression shows issues.

---

## Verification Criteria

- [ ] `lerp_layered(a, b, 0.5)` produces tree with all elements from both inputs
- [ ] Elements in both trees have interpolated props at t=0.5
- [ ] Elements only in A fade out (opacity decreases with t)
- [ ] Elements only in B fade in (opacity increases with t)
- [ ] Transform interpolation rotates via shortest path (no 360° spin)
- [ ] Color interpolation produces smooth gradients
- [ ] `lerp_layered_weighted` with 3 states produces weighted blend
- [ ] `fade_element` returns null when opacity below 0.001
- [ ] `augment_with_emerging` injects synthetic elements correctly
- [ ] No mutation of input trees (inputs remain unchanged after lerp)