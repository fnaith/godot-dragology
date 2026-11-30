class_name FixedOp
extends Primitive

var _state: Dictionary

func _init(p_ctx: DragInitContext, p_state: Dictionary) -> void:
    super._init(p_ctx)
    _state = p_state.duplicate(true)
    name = "fixed"

func frame(p_frame: DragFrame) -> DragResult:
    var preview = ctx.draggable.call(_state, ctx.dragged_id) if ctx and ctx.draggable.is_valid() else null
    if preview:
        preview.update_global_transforms()
    var result = DragResult.new()
    result.preview = preview
    result.drop_state = _state.duplicate(true)
    result.gap = 0.0
    result.active_path = "fixed"
    result.grab_pos = _compute_grab_pos(preview)
    if result.grab_pos != Vector2(INF, INF):
        result.gap = p_frame.pointer.distance_to(result.grab_pos)
    return result
