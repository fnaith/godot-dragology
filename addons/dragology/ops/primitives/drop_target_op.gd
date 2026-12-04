class_name DropTargetOp
extends Primitive

var _target_id: String
var _state: Dictionary

func _init(p_ctx: DragInitContext, p_target_id: String, p_state: Dictionary) -> void:
    super._init(p_ctx)
    _target_id = p_target_id
    _state = p_state.duplicate(true)
    name = "dropTarget"

func frame(p_frame: DragFrame) -> DragResult:
    # Check if pointer is over target element
    var start_preview = ctx.draggable.call(ctx.start_state, ctx.dragged_id)
    start_preview.update_global_transforms()
    var target_element = _find_element_by_id(start_preview, _target_id)
    if target_element:
        var bounds = target_element._dragology_get_bounds()
        var global_bounds = _transform_bounds(bounds, target_element.global_transform)
        if global_bounds.has_point(p_frame.pointer):
            var result = DragResult.new()
            result.preview = ctx.draggable.call(_state, ctx.dragged_id)
            result.preview.update_global_transforms()
            result.drop_state = _state.duplicate(true)
            result.gap = 0.0
            result.active_path = "dropTarget"
            result.grab_pos = _compute_grab_pos(result.preview)
            return result

    # Not over target
    var result = DragResult.new()
    result.preview = ctx.draggable.call(ctx.start_state, ctx.dragged_id)
    result.preview.update_global_transforms()
    result.drop_state = ctx.start_state.duplicate(true)
    result.gap = INF
    result.active_path = "dropTarget:none"
    result.grab_pos = _compute_grab_pos(result.preview)
    return result

func _find_element_by_id(p_element: DragElement, p_id: String) -> DragElement:
    if p_element == null:
        return null
    if p_element.id == p_id:
        return p_element
    for child in p_element.children:
        var found = _find_element_by_id(child, p_id)
        if found:
            return found
    return null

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

func tree_view(p_props: Dictionary = {}) -> Dictionary:
    var result = super.tree_view(p_props)
    result["label"] = "dropTarget"
    return result
