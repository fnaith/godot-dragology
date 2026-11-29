class_name Operator
extends RefCounted

var name: String = "operator"
var ctx: DragInitContext = null

func _init(p_ctx: DragInitContext = null) -> void:
    ctx = p_ctx

func frame(frame: DragFrame) -> DragResult:
    push_error("Operator.frame not implemented in %s" % get_class())
    return null

func tree_view(props: Dictionary = {}) -> Dictionary:
    return { "type": "box", "label": name, "children": [] }

func overlay_vis(props: Dictionary = {}) -> Array:
    return []