class_name GroupElement
extends DragElement

func _init(p_id: String = "", p_props: Dictionary = {}) -> void:
    super._init(p_id)
    props = p_props.duplicate(true)

func _dragology_get_interpolatable_props() -> Dictionary:
    return {
        "position": global_transform.origin,
        "rotation": global_transform.get_rotation(),
        "scale": global_transform.get_scale(),
    }

func _dragology_get_bounds() -> Rect2:
    # Recurse into children
    if children.is_empty():
        return Rect2(0, 0, 0, 0)
    var bounds = Rect2(0, 0, 0, 0)
    var first = true
    for child in children:
        var child_bounds = child._dragology_get_bounds()
        var transformed = _transform_bounds(child_bounds, child.transform)
        if first:
            bounds = transformed
            first = false
        else:
            bounds = _union_bounds(bounds, transformed)
    return bounds

func _transform_bounds(p_bounds: Rect2, p_transform: Transform2D) -> Rect2:
    if p_bounds.size == Vector2.ZERO:
        return p_bounds
    var corners = [
        p_transform * Vector2(p_bounds.position.x, p_bounds.position.y),
        p_transform * Vector2(p_bounds.position.x + p_bounds.size.x, p_bounds.position.y),
        p_transform * Vector2(p_bounds.position.x + p_bounds.size.x, p_bounds.position.y + p_bounds.size.y),
        p_transform * Vector2(p_bounds.position.x, p_bounds.position.y + p_bounds.size.y),
    ]
    var min_x = corners[0].x; var min_y = corners[0].y
    var max_x = corners[0].x; var max_y = corners[0].y
    for c in corners:
        min_x = minf(min_x, c.x); min_y = minf(min_y, c.y)
        max_x = maxf(max_x, c.x); max_y = maxf(max_y, c.y)
    return Rect2(min_x, min_y, max_x - min_x, max_y - min_y)

func _union_bounds(a: Rect2, b: Rect2) -> Rect2:
    if a.size == Vector2.ZERO:
        return b
    if b.size == Vector2.ZERO:
        return a
    var min_x = minf(a.position.x, b.position.x)
    var min_y = minf(a.position.y, b.position.y)
    var max_x = maxf(a.position.x + a.size.x, b.position.x + b.size.x)
    var max_y = maxf(a.position.y + a.size.y, b.position.y + b.size.y)
    return Rect2(min_x, min_y, max_x - min_x, max_y - min_y)

func _dragology_interpolate_props(p_start: Dictionary, p_end: Dictionary, p_t: float) -> void:
    super._dragology_interpolate_props(p_start, p_end, p_t)

func _reset_for_pool() -> void:
    super._reset_for_pool()

func _clone(p_clone_children: bool = true) -> DragElement:
    var c = GroupElement.new(id, props)
    c.parent = parent; c.transform = transform; c.global_transform = global_transform
    c.stacking_path = stacking_path.duplicate(); c.z_index_override = z_index_override
    c.drag_spec_callback = drag_spec_callback
    for child in children: c.add_child(child._clone())
    return c
