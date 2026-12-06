class_name VaryFuncOp
extends Primitive

var _init_params: Array
var _state_from_params: Callable
var _opts: Dictionary
var _minimizer: DistanceMinimizer
var _constraints_fn: Callable
var _last_result_params: Array = []

func _init(p_ctx: DragInitContext, p_init_params: Array, p_state_from_params: Callable, p_opts: Dictionary = {}) -> void:
	super._init(p_ctx)
	_init_params = p_init_params.duplicate(true)
	_state_from_params = p_state_from_params
	_opts = p_opts.duplicate(true)
	name = "varyFunc"

	var init_params: Array = _init_params.duplicate(true)
	var initial_state = _call_state_from_params(init_params)

	var pin_readers: Array = []
	var pin_targets: Array = []
	if _opts.has("pin"):
		var pin_opt = _opts["pin"]
		if pin_opt is Callable:
			pin_readers = [pin_opt]
		elif pin_opt is Array:
			pin_readers = pin_opt.duplicate()
		for pr in pin_readers:
			if pr is Callable:
				var v = pr.call(initial_state)
				if v is Array:
					for vv in v: pin_targets.append(float(vv))
				else:
					pin_targets.append(float(v))
			else:
				pin_targets.append(float(pr))

	var num_constraints = 0
	if _opts.has("constraint") and _opts["constraint"] is Callable:
		var cs = _opts["constraint"].call(initial_state)
		if cs is Array:
			num_constraints = cs.size()
		elif cs != null:
			num_constraints = 1
	num_constraints += pin_targets.size() * 2

	_minimizer = DistanceMinimizer.new(init_params, num_constraints)
	_last_result_params = init_params.duplicate()

	if (_opts.has("constraint") and _opts["constraint"] is Callable) or pin_targets.size() > 0:
		var constraint_func: Callable = _opts["constraint"] if (_opts.has("constraint") and _opts["constraint"] is Callable) else Callable()
		_constraints_fn = func(params: PackedFloat64Array) -> Array:
			var st = _call_state_from_params(_packed_to_array(params))
			var out: Array = []
			if constraint_func.is_valid():
				var result = constraint_func.call(st)
				if result is Array:
					out.append_array(result)
				elif result != null:
					out.append(float(result))
			var pin_cur: Array = []
			for pr in pin_readers:
				if pr is Callable:
					var v = pr.call(st)
					if v is Array:
						for vv in v: pin_cur.append(float(vv))
					else:
						pin_cur.append(float(v))
				else:
					pin_cur.append(float(pr))
			for pi in range(min(pin_cur.size(), pin_targets.size())):
				var cur = float(pin_cur[pi])
				var target = float(pin_targets[pi])
				out.append(cur - target)
				out.append(target - cur)
			return out
	else:
		_constraints_fn = Callable()

func _call_state_from_params(params: Array) -> Dictionary:
	if _state_from_params.is_valid():
		var s = _state_from_params.call(params)
		if s is Dictionary:
			return s
	return {}

func _packed_to_array(params: PackedFloat64Array) -> Array:
	var out = []
	for i in range(params.size()):
		out.append(params[i])
	return out

func frame(p_frame: DragFrame) -> DragResult:
	var params_to_point = func(params: PackedFloat64Array) -> Vector2:
		var trial_state = _call_state_from_params(_packed_to_array(params))
		var preview = ctx.draggable.call(trial_state, ctx.dragged_id) if ctx and ctx.draggable.is_valid() else null
		if preview:
			preview.update_global_transforms()
		var elem = _find_element_by_id(preview, ctx.dragged_id)
		if elem:
			var local_off = elem._dragology_get_local_offset() if elem.has_method("_dragology_get_local_offset") else Vector2.ZERO
			return elem.global_transform * (local_off + ctx.anchor_pos)
		return Vector2(INF, INF)

	var options: Dictionary = {}
	if _constraints_fn.is_valid():
		options["constraints"] = func(params: PackedFloat64Array) -> Array:
			return _constraints_fn.call(params)

	var result_params: PackedFloat64Array = _minimizer.minimize(p_frame.pointer, params_to_point, options)

	_last_result_params = []
	for i in range(result_params.size()):
		_last_result_params.append(result_params[i])

	var optimized_state = _call_state_from_params(_last_result_params)
	var preview = ctx.draggable.call(optimized_state, ctx.dragged_id) if ctx and ctx.draggable.is_valid() else null
	if preview:
		preview.update_global_transforms()

	var result = DragResult.new()
	result.preview = preview
	result.drop_state = optimized_state.duplicate(true) if optimized_state is Dictionary else {}
	result.active_path = "varyFunc"
	var elem = _find_element_by_id(preview, ctx.dragged_id)
	if elem:
		var local_off = elem._dragology_get_local_offset() if elem.has_method("_dragology_get_local_offset") else Vector2.ZERO
		var grab = elem.global_transform * (local_off + ctx.anchor_pos)
		result.grab_pos = grab
		result.gap = p_frame.pointer.distance_to(grab)
	else:
		result.gap = INF
	return result
