class_name WithBranchTransitionOp
extends Modifier

var _duration_ms: float = 100.0
var _lerp_transform: bool = true
var _previous_branch: String = ""
var _last_frame_ms: int = 0
var _display_preview: DragElement = null
var _display_grab_pos: Vector2 = Vector2(INF, INF)
var _target_preview: DragElement = null
var _target_grab_pos: Vector2 = Vector2(INF, INF)

func _init(p_ctx: DragInitContext, p_inner: Operator, p_duration_ms: float, p_lerp_transform: bool = true) -> void:
	super._init(p_ctx, p_inner)
	_duration_ms = max(p_duration_ms, 0.0)
	_lerp_transform = p_lerp_transform
	name = "withBranchTransition"

func frame(p_frame: DragFrame) -> DragResult:
	var inner_result = inner.frame(p_frame) if inner else null
	if inner_result == null:
		return null

	var now_ms = Time.get_ticks_msec()
	var dt_ms = 16.0
	if _last_frame_ms > 0:
		dt_ms = clampf(float(now_ms - _last_frame_ms), 1.0, 100.0)
	_last_frame_ms = now_ms

	var current_branch = inner_result.active_path
	var branch_changed = current_branch != _previous_branch and _previous_branch != ""
	_previous_branch = current_branch

	_target_preview = inner_result.preview
	_target_grab_pos = inner_result.grab_pos

	var result = DragResult.new()
	result.drop_state = inner_result.drop_state
	result.active_path = inner_result.active_path

	# No transition configured: pass through.
	if _duration_ms <= 0.0 or _display_preview == null or inner_result.preview == null:
		_display_preview = inner_result.preview
		_display_grab_pos = inner_result.grab_pos
		result.preview = inner_result.preview
		result.grab_pos = inner_result.grab_pos
		result.gap = inner_result.gap
		result.needs_frame = inner_result.needs_frame if inner_result else false
		return result

	# Continuous retargeting (no timer restart on rapid branch switches).
	# Gentler tau to avoid a visible "snap" on first frame when entering a list.
	var tau = maxf(_duration_ms * 0.75, 1.0)
	var alpha = 1.0 - exp(-dt_ms / tau)

	_display_preview = InterpolationEngine.lerp_element(_display_preview, _target_preview, alpha)
	# Don't lerp the dragged element itself; outer floating keeps it on pointer and avoids "pulled into slot" feel.
	if ctx and ctx.dragged_id != "":
		var _drag_in_target = _find_element_by_id(_target_preview, ctx.dragged_id)
		var _drag_in_display = _find_element_by_id(_display_preview, ctx.dragged_id)
		if _drag_in_target != null and _drag_in_display != null:
			_drag_in_display.transform = _drag_in_target.transform
	_dedupe_ids(_display_preview, {})
	if _display_grab_pos.is_finite() and _target_grab_pos.is_finite():
		# Opacity-only mode: keep appear/disappear fade but snap positions to target (no motion lag).
		if not _lerp_transform:
			_snap_transforms_to_target(_display_preview, _target_preview)
		_display_grab_pos = _display_grab_pos.lerp(_target_grab_pos, alpha)
	else:
		_display_grab_pos = _target_grab_pos

	# Stop requesting frames when very close (avoid early snap causing jumps).
	var done = false
	if _display_grab_pos.is_finite() and _target_grab_pos.is_finite():
		done = _display_grab_pos.distance_to(_target_grab_pos) < 0.35
	if done:
		_display_preview = _target_preview
		_display_grab_pos = _target_grab_pos

	result.preview = _display_preview
	# Keep logical grab/gap from inner result so whenFar/closest decisions are not distorted by visual smoothing.
	result.grab_pos = inner_result.grab_pos
	result.gap = inner_result.gap
	result.needs_frame = (not done) or (inner_result.needs_frame if inner_result else false)
	return result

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

func _dedupe_ids(p_element: DragElement, p_seen: Dictionary) -> void:
	if p_element == null:
		return
	var unique: Array[DragElement] = []
	for child in p_element.children:
		if child == null:
			continue
		var cid = str(child.id)
		if cid != "" and p_seen.has(cid):
			continue
		if cid != "":
			p_seen[cid] = true
		unique.append(child)
		_dedupe_ids(child, p_seen)
	p_element.children = unique


func _snap_transforms_to_target(p_display: DragElement, p_target: DragElement) -> void:
	if p_display == null or p_target == null:
		return
	var target_by_id: Dictionary = {}
	_collect_by_id(p_target, target_by_id)
	_apply_target_transforms(p_display, target_by_id)

func _collect_by_id(p_el: DragElement, p_out: Dictionary) -> void:
	if p_el == null:
		return
	if p_el.id != "":
		p_out[p_el.id] = p_el
	for c in p_el.children:
		_collect_by_id(c, p_out)

func _apply_target_transforms(p_display: DragElement, p_target_by_id: Dictionary) -> void:
	if p_display == null:
		return
	if p_display.id != "" and p_target_by_id.has(p_display.id):
		var tgt = p_target_by_id[p_display.id]
		p_display.transform = tgt.transform
	for c in p_display.children:
		_apply_target_transforms(c, p_target_by_id)
