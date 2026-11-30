class_name SwitchToStateAndFollowOp
extends Primitive

var _state: Dictionary
var _follow_id: String
var _follow_spec: DragSpec = null
var _switched: bool = false

func _init(p_ctx: DragInitContext, p_state: Dictionary, p_follow_id: String, p_follow_spec = null) -> void:
    super._init(p_ctx)
    _state = p_state.duplicate(true)
    _follow_id = p_follow_id
    _follow_spec = p_follow_spec
    name = "switchToStateAndFollow"

func frame(p_frame: DragFrame) -> DragResult:
    if not _switched:
        _switched = true
        ctx.start_state = _state.duplicate(true)
        ctx.dragged_id = _follow_id
        if _follow_spec:
            var new_op = DragSpecToBehavior.compile(_follow_spec, ctx)
            if new_op:
                return new_op.frame(p_frame)

    if _follow_spec:
        var op = DragSpecToBehavior.compile(_follow_spec, ctx)
        if op:
            return op.frame(p_frame)

    var result = DragResult.new()
    result.preview = ctx.draggable.call(ctx.start_state, ctx.dragged_id)
    result.drop_state = ctx.start_state.duplicate(true)
    result.gap = INF
    result.active_path = "switchToStateAndFollow"
    result.grab_pos = _compute_grab_pos(result.preview)
    return result

func tree_view(p_props: Dictionary = {}) -> Dictionary:
    var result = super.tree_view(p_props)
    result["label"] = "switchToStateAndFollow"
    return result
