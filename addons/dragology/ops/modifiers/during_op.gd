class_name DuringOp
extends Modifier

var _func: Callable

func _init(p_ctx: DragInitContext, p_inner: Operator, p_func: Callable) -> void:
    super._init(p_ctx, p_inner)
    _func = p_func
    name = "during"

func frame(p_frame: DragFrame) -> DragResult:
    var inner_result = inner.frame(p_frame) if inner else null
    if inner_result == null:
        return null
    var transformed_preview = _func.call(inner_result.preview, p_frame)
    var result = DragResult.new()
    result.preview = transformed_preview
    result.drop_state = inner_result.drop_state
    result.gap = inner_result.gap
    result.active_path = inner_result.active_path
    result.grab_pos = inner_result.grab_pos
    return result
