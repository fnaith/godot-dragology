class_name OnDropOp
extends Modifier

var _func: Callable

func _init(p_ctx: DragInitContext, p_inner: Operator, p_func: Callable) -> void:
    super._init(p_ctx, p_inner)
    _func = p_func
    name = "onDrop"

func frame(p_frame: DragFrame) -> DragResult:
    var inner_result = inner.frame(p_frame) if inner else null
    if inner_result == null:
        return null
    var transformed_state = _func.call(inner_result.drop_state)
    var result = DragResult.new()
    result.preview = inner_result.preview
    result.drop_state = transformed_state
    result.gap = inner_result.gap
    result.active_path = inner_result.active_path
    result.grab_pos = inner_result.grab_pos
    return result
