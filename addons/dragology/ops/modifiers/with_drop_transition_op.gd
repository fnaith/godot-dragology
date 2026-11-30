class_name WithDropTransitionOp
extends Modifier

var _mode: String = "cubic-out"

func _init(p_ctx: DragInitContext, p_inner: Operator, p_mode: String) -> void:
    super._init(p_ctx, p_inner)
    _mode = p_mode
    name = "withDropTransition"

func frame(p_frame: DragFrame) -> DragResult:
    var inner_result = inner.frame(p_frame) if inner else null
    if inner_result == null:
        return null
    var result = DragResult.new()
    result.preview = inner_result.preview
    result.drop_state = inner_result.drop_state
    result.gap = inner_result.gap
    result.active_path = inner_result.active_path
    result.grab_pos = inner_result.grab_pos
    if result.preview:
        result.preview.props["_drop_transition"] = _mode
    return result
