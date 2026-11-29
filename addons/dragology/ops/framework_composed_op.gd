class_name FrameworkComposedOp
extends Operator

# Wraps a user-defined Operator to provide upstream-style active_path composition:
# result.active_path = join(op.name, child_active_path)
var _inner: Operator

func _init(p_ctx: DragInitContext = null, p_inner: Operator = null) -> void:
	super._init(p_ctx)
	_inner = p_inner
	if _inner:
		name = _inner.name

func frame(p_frame: DragFrame) -> DragResult:
	if _inner == null:
		return null
	_inner.ctx = ctx if _inner.ctx == null else _inner.ctx
	var result = _inner.frame(p_frame)
	if result == null:
		return null
	result.active_path = _join_path(_inner.name, result.active_path)
	return result

func _join_path(p_name: String, p_child: String) -> String:
	if p_child == null or p_child == "":
		return p_name
	return p_name + "/" + p_child

func tree_view(props: Dictionary = {}) -> Dictionary:
	if _inner:
		return _inner.tree_view(props)
	return super.tree_view(props)

func overlay_vis(props: Dictionary = {}) -> Array:
	if _inner:
		return _inner.overlay_vis(props)
	return super.overlay_vis(props)
