class_name ChangeResultOp
extends Modifier

var _fn: Callable

func _init(p_ctx: DragInitContext = null, p_inner: Operator = null, p_fn: Callable = Callable()) -> void:
	super._init(p_ctx, p_inner)
	_fn = p_fn
	name = "changeResult"

func frame(p_frame: DragFrame) -> DragResult:
	var result = inner.frame(p_frame) if inner else null
	if result == null or not _fn.is_valid():
		return result
	var changed = _fn.call(result)
	if changed == null:
		return result

	# A new preview may have moved the grab point, so unless changed explicitly
	# sets grab_pos, it's unknown (matches upstream changeResult).
	var changed_preview = _has_key(changed, "preview")
	var changed_grab = _has_key(changed, "grab_pos") or _has_key(changed, "grabPos")
	if changed_preview and not changed_grab:
		result.grab_pos = Vector2(INF, INF)

	_apply_changes(result, changed)
	if changed_preview and not changed_grab:
		result.grab_pos = Vector2(INF, INF)
	return result

func _has_key(p_changed, p_key: String) -> bool:
	if p_changed is Dictionary:
		return p_changed.has(p_key)
	if p_changed is DragResult:
		return true
	return false

func _apply_changes(p_result: DragResult, p_changed) -> void:
	if p_changed is DragResult:
		p_result.preview = p_changed.preview
		p_result.drop_state = p_changed.drop_state.duplicate(true) if p_changed.drop_state is Dictionary else p_changed.drop_state
		p_result.gap = p_changed.gap
		p_result.active_path = p_changed.active_path
		p_result.grab_pos = p_changed.grab_pos
		return
	if p_changed is Dictionary:
		if p_changed.has("preview"):
			p_result.preview = p_changed["preview"]
		if p_changed.has("drop_state"):
			p_result.drop_state = p_changed["drop_state"]
		elif p_changed.has("dropState"):
			p_result.drop_state = p_changed["dropState"]
		if p_changed.has("gap"):
			p_result.gap = float(p_changed["gap"])
		if p_changed.has("active_path"):
			p_result.active_path = str(p_changed["active_path"])
		elif p_changed.has("activePath"):
			p_result.active_path = str(p_changed["activePath"])
		if p_changed.has("grab_pos"):
			var gp = p_changed["grab_pos"]
			p_result.grab_pos = gp if gp is Vector2 else Vector2(INF, INF)
		elif p_changed.has("grabPos"):
			var gp = p_changed["grabPos"]
			p_result.grab_pos = gp if gp is Vector2 else Vector2(INF, INF)
