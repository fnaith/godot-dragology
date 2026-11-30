class_name WithChainingOp
extends Modifier

var _chained_state: Dictionary = {}
var _is_chained: bool = false

func _init(p_ctx: DragInitContext, p_inner: Operator) -> void:
    super._init(p_ctx, p_inner)
    name = "withChaining"

func frame(p_frame: DragFrame) -> DragResult:
    var inner_result = inner.frame(p_frame) if inner else null
    if inner_result == null:
        return null

    if inner_result.gap < 20.0 and not _is_chained:
        _is_chained = true
        _chained_state = inner_result.drop_state.duplicate(true)
        ctx.start_state = _chained_state.duplicate(true)
        var new_result = inner.frame(p_frame)
        if new_result:
            new_result.active_path = inner_result.active_path + "/chained"
            new_result.grab_pos = inner_result.grab_pos
            return new_result

    var result = DragResult.new()
    result.preview = inner_result.preview
    result.drop_state = inner_result.drop_state
    result.gap = inner_result.gap
    result.active_path = inner_result.active_path
    result.grab_pos = inner_result.grab_pos
    return result
