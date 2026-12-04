class_name WithBranchTransitionOp
extends Modifier

var _duration_ms: float = 100.0
var _previous_branch: String = ""
var _transition_start_ms: int = 0
var _old_preview: DragElement = null
var _old_grab_pos: Vector2 = Vector2(INF, INF)
var _last_output_preview: DragElement = null
var _last_output_grab_pos: Vector2 = Vector2(INF, INF)

func _init(p_ctx: DragInitContext, p_inner: Operator, p_duration_ms: float) -> void:
	super._init(p_ctx, p_inner)
	_duration_ms = max(p_duration_ms, 0.0)
	name = "withBranchTransition"

func frame(p_frame: DragFrame) -> DragResult:
	var inner_result = inner.frame(p_frame) if inner else null
	if inner_result == null:
		return null

	var current_branch = inner_result.active_path
	if current_branch != _previous_branch and _previous_branch != "":
		_transition_start_ms = Time.get_ticks_msec()
		_old_preview = _last_output_preview
		_old_grab_pos = _last_output_grab_pos
	_previous_branch = current_branch

	var progress = 1.0
	if _duration_ms > 0 and _transition_start_ms > 0:
		var elapsed = Time.get_ticks_msec() - _transition_start_ms
		progress = clampf(float(elapsed) / _duration_ms, 0.0, 1.0)

	var result = DragResult.new()
	result.drop_state = inner_result.drop_state
	result.active_path = inner_result.active_path

	if progress < 1.0 and _old_preview != null and inner_result.preview != null:
		result.preview = InterpolationEngine.lerp_element(_old_preview, inner_result.preview, progress)
		if _old_grab_pos.is_finite() and inner_result.grab_pos.is_finite():
			result.grab_pos = _old_grab_pos.lerp(inner_result.grab_pos, progress)
		else:
			result.grab_pos = inner_result.grab_pos
		result.gap = p_frame.pointer.distance_to(result.grab_pos) if result.grab_pos.is_finite() else inner_result.gap
		result.needs_frame = true
	else:
		result.preview = inner_result.preview
		result.grab_pos = inner_result.grab_pos
		result.gap = inner_result.gap
		result.needs_frame = inner_result.needs_frame if inner_result else false

	_last_output_preview = result.preview
	_last_output_grab_pos = result.grab_pos
	return result
