class_name Operator
extends RefCounted

var name: String = "operator"
var ctx: DragInitContext = null

func _init(p_ctx: DragInitContext = null) -> void:
    ctx = p_ctx

func frame(p_frame: DragFrame) -> DragResult:
    push_error("Operator.frame not implemented in %s" % get_class())
    return null

func _compute_grab_pos(p_preview: DragElement) -> Vector2:
    if p_preview == null or ctx == null or ctx.dragged_id == "":
        return Vector2(INF, INF)
    var elem = _find_element_by_id(p_preview, ctx.dragged_id)
    if elem:
        var bounds = elem._dragology_get_bounds()
        if bounds.size != Vector2.ZERO:
            var local_center = bounds.position + bounds.size / 2.0
            return elem.global_transform * local_center
        return elem.global_transform.origin
    return Vector2(INF, INF)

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

func tree_view(props: Dictionary = {}) -> Dictionary:
    return { "type": "box", "label": name, "children": [] }

func overlay_vis(props: Dictionary = {}) -> Array:
    return []