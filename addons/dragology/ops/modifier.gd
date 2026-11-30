class_name Modifier
extends Operator

var inner: Operator = null

func _init(p_ctx: DragInitContext = null, p_inner: Operator = null) -> void:
    super._init(p_ctx)
    inner = p_inner

func frame(frame: DragFrame) -> DragResult:
    if inner:
        return inner.frame(frame)
    return null

func tree_view(props: Dictionary = {}) -> Dictionary:
    var result = super.tree_view(props)
    if inner:
        result["children"] = [inner.tree_view(props)]
    return result
