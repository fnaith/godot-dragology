class_name WithSnapRadiusOp
extends Modifier

var _radius: float = 50.0
var _chain: bool = false
var _transition = false

func _init(p_ctx: DragInitContext, p_inner: Operator, p_radius: float, p_opts: Dictionary = {}) -> void:
    super._init(p_ctx, p_inner)
    _radius = p_radius
    _chain = bool(p_opts.get("chain", false))
    _transition = p_opts.get("transition", false)
    name = "withSnapRadius"

func frame(p_frame: DragFrame) -> DragResult:
    var inner_result = inner.frame(p_frame) if inner else null
    if inner_result == null:
        return null
    var grab_pos = inner_result.grab_pos if inner_result.grab_pos != Vector2(INF, INF) else _compute_grab_pos(inner_result.preview)
    var drop_preview = ctx.draggable.call(inner_result.drop_state, ctx.dragged_id)
    var drop_grab_pos = _compute_grab_pos(drop_preview)
    var snapped = false
    if grab_pos != Vector2(INF, INF) and drop_grab_pos != Vector2(INF, INF):
        snapped = grab_pos.distance_squared_to(drop_grab_pos) <= _radius * _radius
    else:
        snapped = inner_result.gap <= _radius

    if snapped:
        var result = DragResult.new()
        result.preview = drop_preview
        result.drop_state = inner_result.drop_state
        result.gap = inner_result.gap
        result.active_path = inner_result.active_path
        result.grab_pos = drop_grab_pos
        if _chain:
            result.chain_now = {"transition": _transition}
        return result

    inner_result.grab_pos = grab_pos
    return inner_result
