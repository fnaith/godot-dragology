class_name DuringOp
extends Modifier

var _func: Callable

func _init(p_ctx: DragInitContext, p_inner: Operator, p_func: Callable) -> void:
	super._init(p_ctx, p_inner)
	_func = p_func
	name = "during"

func frame(p_frame: DragFrame) -> DragResult:
	var inner_result = inner.frame(p_frame) if inner else null
	if inner_result == null:
		return null
	var transformed_state = inner_result.drop_state
	if _func.is_valid():
		var argc = _func.get_argument_count()
		if argc == 2:
			transformed_state = _func.call(inner_result.drop_state.duplicate(true), p_frame)
		else:
			transformed_state = _func.call(inner_result.drop_state.duplicate(true))
	if not (transformed_state is Dictionary):
		transformed_state = inner_result.drop_state

	var preview = ctx.draggable.call(transformed_state, ctx.dragged_id) if ctx and ctx.draggable.is_valid() else inner_result.preview
	if preview:
		preview.update_global_transforms()

	var result = DragResult.new()
	result.preview = preview
	result.drop_state = transformed_state.duplicate(true) if transformed_state is Dictionary else inner_result.drop_state
	result.active_path = inner_result.active_path
	result.grab_pos = _compute_grab_pos(preview)
	result.gap = p_frame.pointer.distance_to(result.grab_pos) if result.grab_pos != Vector2(INF, INF) else INF
	return result
