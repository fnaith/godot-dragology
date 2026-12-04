class_name CustomElementWrapper
extends DragElement

var wrapped_node: Node = null

func _init(p_id: String = "", p_node: Node = null) -> void:
    super._init(p_id)
    wrapped_node = p_node

func _dragology_get_interpolatable_props() -> Dictionary:
    if wrapped_node and wrapped_node.has_method("_dragology_get_interpolatable_props"):
        return wrapped_node._dragology_get_interpolatable_props()
    return super._dragology_get_interpolatable_props()

func _dragology_get_bounds() -> Rect2:
    if wrapped_node and wrapped_node.has_method("_dragology_get_bounds"):
        return wrapped_node._dragology_get_bounds()
    # Fallback for Control nodes
    if wrapped_node is Control:
        return wrapped_node.get_rect()
    return Rect2(0, 0, 0, 0)

func _dragology_interpolate_props(start_props: Dictionary, end_props: Dictionary, t: float) -> void:
    if wrapped_node and wrapped_node.has_method("_dragology_interpolate_props"):
        wrapped_node._dragology_interpolate_props(start_props, end_props, t)
    else:
        super._dragology_interpolate_props(start_props, end_props, t)

func _reset_for_pool() -> void:
    super._reset_for_pool()
    wrapped_node = null

func _clone(p_clone_children: bool = true) -> DragElement:
    var clone = CustomElementWrapper.new(id, wrapped_node)
    clone.parent = parent
    clone.transform = transform
    clone.global_transform = global_transform
    clone.stacking_path = stacking_path.duplicate()
    clone.z_index_override = z_index_override
    clone.props = props.duplicate(true)
    clone.drag_spec_callback = drag_spec_callback
    return clone
