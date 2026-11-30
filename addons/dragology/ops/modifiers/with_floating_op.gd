class_name WithFloatingOp
extends Modifier

var _dragged_id: String = ""

func _init(p_ctx: DragInitContext, p_inner: Operator, p_opts: Dictionary = {}) -> void:
    super._init(p_ctx, p_inner)
    _dragged_id = p_ctx.dragged_id
    name = "withFloating"

func frame(p_frame: DragFrame) -> DragResult:
    var inner_result = inner.frame(p_frame) if inner else null
    if inner_result == null:
        return null
    # Detach dragged element: make it follow pointer directly
    if inner_result.preview:
        var dragged_elem = _find_element_by_id(inner_result.preview, _dragged_id)
        if dragged_elem:
            dragged_elem.transform.origin = p_frame.pointer
    var result = DragResult.new()
    result.preview = inner_result.preview
    result.drop_state = inner_result.drop_state
    result.gap = inner_result.gap
    result.active_path = inner_result.active_path
    result.grab_pos = inner_result.grab_pos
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
