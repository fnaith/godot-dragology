class_name WithSnapRadiusOp
extends Modifier

var _radius: float = 50.0

func _init(p_ctx: DragInitContext, p_inner: Operator, p_radius: float, p_opts: Dictionary = {}) -> void:
    super._init(p_ctx, p_inner)
    _radius = p_radius
    name = "withSnapRadius"

func frame(p_frame: DragFrame) -> DragResult:
    var inner_result = inner.frame(p_frame) if inner else null
    if inner_result == null:
        return null
    if inner_result.gap > _radius:
        return inner_result
    # Within radius: snap preview toward drop state
    var t = 1.0 - (inner_result.gap / _radius)
    var drop_preview = ctx.draggable.call(inner_result.drop_state, ctx.dragged_id)
    var blended = InterpolationEngine.lerp_element(inner_result.preview, drop_preview, t, "a")
    var result = DragResult.new()
    result.preview = blended
    result.drop_state = inner_result.drop_state
    result.gap = inner_result.gap
    result.active_path = inner_result.active_path
    result.grab_pos = inner_result.grab_pos
    return result