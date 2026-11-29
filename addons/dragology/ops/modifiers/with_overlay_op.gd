class_name WithOverlayOp
extends Modifier

var _overlay_func: Callable
var _last_frame: DragFrame = null

func _init(p_ctx: DragInitContext, p_inner: Operator, p_overlay_func: Callable) -> void:
    super._init(p_ctx, p_inner)
    _overlay_func = p_overlay_func
    name = "withOverlay"

func frame(p_frame: DragFrame) -> DragResult:
    _last_frame = p_frame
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
        result.preview.props["_overlay"] = _overlay_func.call(p_frame.pointer)
    return result