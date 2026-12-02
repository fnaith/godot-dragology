class_name SwitchToStateAndFollowOp
extends Primitive

var _state: Dictionary
var _follow_id: String
var _follow_spec: DragSpec = null
var _follow_op: Operator = null
var _switched: bool = false

func _init(p_ctx: DragInitContext, p_state: Dictionary, p_follow_id: String, p_follow_spec = null) -> void:
	super._init(p_ctx)
	_state = p_state.duplicate(true)
	_follow_id = p_follow_id
	_follow_spec = p_follow_spec
	name = "switchToStateAndFollow"

func frame(p_frame: DragFrame) -> DragResult:
	if not _switched:
		_switched = true
		ctx.start_state = _state.duplicate(true)
		ctx.dragged_id = _follow_id
		_follow_op = _resolve_follow_op(p_frame)
		if _follow_op:
			return _follow_op.frame(p_frame)

	if _follow_op:
		return _follow_op.frame(p_frame)

	# Fallback: static preview if no follow spec/callback found
	var preview = ctx.draggable.call(ctx.start_state, ctx.dragged_id) if ctx and ctx.draggable.is_valid() else null
	if preview:
		preview.update_global_transforms()
	var result = DragResult.new()
	result.preview = preview
	result.drop_state = ctx.start_state.duplicate(true)
	result.gap = INF
	result.active_path = "switchToStateAndFollow"
	result.grab_pos = _compute_grab_pos(preview)
	return result

func _resolve_follow_op(p_frame: DragFrame) -> Operator:
	if _follow_spec != null:
		return DragSpecToBehavior.compile(_follow_spec, ctx)

	if ctx == null or not ctx.draggable.is_valid():
		return null
	var preview = ctx.draggable.call(ctx.start_state, ctx.dragged_id)
	if preview == null:
		return null
	preview.update_global_transforms()
	var elem = _find_element_by_id(preview, ctx.dragged_id)
	if elem == null or not elem.drag_spec_callback.is_valid():
		return null
	var spec = elem.drag_spec_callback.call()
	if spec == null:
		return null
	return DragSpecToBehavior.compile(spec, ctx)

func tree_view(p_props: Dictionary = {}) -> Dictionary:
	var result = super.tree_view(p_props)
	result["label"] = "switchToStateAndFollow"
	return result
