class_name WithOverlayOp
extends Modifier

var _overlay_func: Callable
var _overlay_element: DragElement = null
var _last_frame: DragFrame = null
var _overlay_counter: int = 0

func _init(p_ctx: DragInitContext, p_inner: Operator, p_overlay) -> void:
    super._init(p_ctx, p_inner)
    if p_overlay is Callable:
        _overlay_func = p_overlay
    elif p_overlay is DragElement:
        _overlay_element = p_overlay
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
        var overlay_content = _overlay_element
        if _overlay_func.is_valid():
            overlay_content = _overlay_func.call(p_frame.pointer)
        if overlay_content is DragElement:
            _overlay_counter += 1
            var overlay_group = GroupElement.new("overlay-" + str(_overlay_counter))
            overlay_group.props["dragologyZIndex"] = 1000
            var cloned = overlay_content._clone()
            _prefix_ids(cloned, "overlay-" + str(_overlay_counter) + "-")
            overlay_group.add_child(cloned)
            # Add overlay to preview root
            if result.preview is GroupElement:
                result.preview = result.preview._clone()
                result.preview.add_child(overlay_group)
            else:
                var wrapper = GroupElement.new("overlay-wrap-" + str(_overlay_counter))
                wrapper.add_child(result.preview._clone())
                wrapper.add_child(overlay_group)
                result.preview = wrapper
    return result

func _prefix_ids(p_element: DragElement, p_prefix: String) -> void:
    if p_element.id != "":
        p_element.id = p_prefix + p_element.id
    for child in p_element.children:
        _prefix_ids(child, p_prefix)
