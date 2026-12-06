class_name VaryOp
extends Primitive

var _state: Dictionary
var _params: Array
var _opts: Dictionary
var _minimizer: DistanceMinimizer
var _constraints_fn: Callable
var _last_result_params: Array = []
var _cached_preview: DragElement = null
var _cached_grab := Vector2(INF, INF)
var _cached_is_translation := false
var _cached_j0 := Vector2(1, 0)
var _cached_j1 := Vector2(0, 1)
var _cached_params := PackedFloat64Array()

func _init(p_ctx: DragInitContext, p_state: Dictionary, p_params: Array, p_opts: Dictionary = {}) -> void:
    super._init(p_ctx)
    _state = p_state.duplicate(true)
    _params = p_params.duplicate(true)
    _opts = p_opts.duplicate(true)

    # Build initial params
    var init_params: Array = []
    for p in _params:
        init_params.append(COBYLAOptimizer.resolve_param(_state, p))

    # Pin support: pin readers return values that must remain equal to initial values.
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
                var v = pr.call(_state)
                if v is Array:
                    for vv in v: pin_targets.append(float(vv))
                else:
                    pin_targets.append(float(v))
            else:
                pin_targets.append(float(pr))

    # Count constraints
    var num_constraints = 0
    if _opts.has("constraint") and _opts["constraint"] is Callable:
        var cs = _opts["constraint"].call(_state)
        if cs is Array:
            num_constraints = cs.size()
        elif cs != null:
            num_constraints = 1
    num_constraints += pin_targets.size() * 2

    _minimizer = DistanceMinimizer.new(init_params, num_constraints)
    _last_result_params = init_params.duplicate()

    # Constraint function: takes params array, returns constraint values
    if (_opts.has("constraint") and _opts["constraint"] is Callable) or pin_targets.size() > 0:
        var constraint_func: Callable = _opts["constraint"] if (_opts.has("constraint") and _opts["constraint"] is Callable) else Callable()
        _constraints_fn = func(params: PackedFloat64Array) -> Array:
            var trial_state = _state.duplicate(true)
            for i in range(_params.size()):
                COBYLAOptimizer.set_param(trial_state, _params[i], params[i])
            var out: Array = []
            if constraint_func.is_valid():
                var result = constraint_func.call(trial_state)
                if result is Array:
                    out.append_array(result)
                elif result != null:
                    out.append(float(result))
            var pin_cur: Array = []
            for pr in pin_readers:
                if pr is Callable:
                    var v = pr.call(trial_state)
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

    name = "vary"

func frame(p_frame: DragFrame) -> DragResult:
    # params to point: render draggable with given params, return dragged element pos
    var params_to_point = func(params: PackedFloat64Array) -> Vector2:
        var trial_state = _state.duplicate(true)
        for i in range(_params.size()):
            COBYLAOptimizer.set_param(trial_state, _params[i], params[i])
        var preview = ctx.draggable.call(trial_state, ctx.dragged_id)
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

    var result_params: PackedFloat64Array
    var fast_translation := false
    var fast_j0 := Vector2.ZERO
    var fast_j1 := Vector2.ZERO
    var fast_pred_grab := Vector2(INF, INF)
    # Fast path: no constraints, 1-2 numeric params -> direct linear solve (per-frame Jacobian).
    if not _constraints_fn.is_valid() and _params.size() <= 2 and _params.size() > 0:
        var base_params = PackedFloat64Array()
        base_params.resize(_params.size())
        for i in range(_params.size()):
            base_params[i] = COBYLAOptimizer.resolve_param(_state, _params[i])
        var skip_solve = _cached_is_translation and _cached_preview != null and _cached_grab.is_finite() and _cached_params.size() == _params.size() and (_params.size() == 2 or _params.size() == 1)
        if skip_solve:
            # Guard against stale cache after branch re-entry / external preview changes.
            var _cg_elem = _find_element_by_id(_cached_preview, ctx.dragged_id)
            if _cg_elem == null:
                skip_solve = false
            else:
                _cached_preview.update_global_transforms()
                var _cg_off = _cg_elem._dragology_get_local_offset() if _cg_elem.has_method("_dragology_get_local_offset") else Vector2.ZERO
                var _cg_now = _cg_elem.global_transform * (_cg_off + ctx.anchor_pos)
                if _cg_now.distance_squared_to(_cached_grab) > 4.0:
                    skip_solve = false
        if skip_solve:
            if _params.size() == 2:
                var dx = p_frame.pointer.x - _cached_grab.x
                var dy = p_frame.pointer.y - _cached_grab.y
                result_params = PackedFloat64Array([_cached_params[0] + dx, _cached_params[1] + dy])
                fast_translation = true
                fast_pred_grab = Vector2(_cached_grab.x + dx, _cached_grab.y + dy)
            else:
                var j = _cached_j0
                var denom = j.dot(j)
                var dparam = 0.0
                if denom > 1e-8:
                    dparam = j.dot(p_frame.pointer - _cached_grab) / denom
                result_params = PackedFloat64Array([_cached_params[0] + dparam])
                fast_translation = true
                fast_j0 = j
                fast_pred_grab = _cached_grab + j * dparam
        else:
            var base_pos = params_to_point.call(base_params)
            if base_pos != Vector2(INF, INF):
                var err = p_frame.pointer - base_pos
                var try_params = base_params.duplicate()
                if _params.size() == 1:
                    var p1 = base_params.duplicate()
                    p1[0] += 1.0
                    var pos1 = params_to_point.call(p1)
                    var j = pos1 - base_pos
                    var denom = j.dot(j)
                    if denom > 1e-8:
                        try_params[0] = base_params[0] + j.dot(err) / denom
                    else:
                        try_params[0] = base_params[0]
                    var pred_pos_1d = base_pos + j * (try_params[0] - base_params[0])
                    var is_translation_1d = (j - Vector2(1, 0)).length() < 0.05 or (j - Vector2(0, 1)).length() < 0.05 or (j - Vector2(-1, 0)).length() < 0.05 or (j - Vector2(0, -1)).length() < 0.05
                    if pred_pos_1d.distance_squared_to(p_frame.pointer) <= 0.25:
                        result_params = try_params
                        fast_translation = is_translation_1d
                        fast_j0 = j
                        fast_pred_grab = pred_pos_1d
                    else:
                        var try_pos_1d = params_to_point.call(try_params)
                        if try_pos_1d == Vector2(INF, INF) or try_pos_1d.distance_squared_to(p_frame.pointer) > maxf(base_pos.distance_squared_to(p_frame.pointer) * 0.01, 0.25):
                            result_params = _minimizer.minimize(p_frame.pointer, params_to_point, options)
                        else:
                            result_params = try_params
                            fast_translation = is_translation_1d
                            fast_j0 = j
                            fast_pred_grab = try_pos_1d
                else:
                    var p1 = base_params.duplicate(); p1[0] += 1.0
                    var p2 = base_params.duplicate(); p2[1] += 1.0
                    var j0 = params_to_point.call(p1) - base_pos
                    var j1 = params_to_point.call(p2) - base_pos
                    var det = j0.x * j1.y - j0.y * j1.x
                    if absf(det) > 1e-8:
                        var dx0 = (err.x * j1.y - err.y * j1.x) / det
                        var dx1 = (j0.x * err.y - j0.y * err.x) / det
                        try_params[0] = base_params[0] + dx0
                        try_params[1] = base_params[1] + dx1
                        var pred_pos = base_pos + j0 * dx0 + j1 * dx1
                        var is_translation = (j0 - Vector2(1, 0)).length() < 0.05 and (j1 - Vector2(0, 1)).length() < 0.05
                        if pred_pos.distance_squared_to(p_frame.pointer) <= 0.25:
                            result_params = try_params
                            fast_translation = is_translation
                            fast_j0 = j0
                            fast_j1 = j1
                            fast_pred_grab = pred_pos
                        else:
                            var try_pos = params_to_point.call(try_params)
                            if try_pos == Vector2(INF, INF) or try_pos.distance_squared_to(p_frame.pointer) > maxf(base_pos.distance_squared_to(p_frame.pointer) * 0.01, 0.25):
                                result_params = _minimizer.minimize(p_frame.pointer, params_to_point, options)
                            else:
                                result_params = try_params
                                fast_translation = is_translation
                                fast_j0 = j0
                                fast_j1 = j1
                                fast_pred_grab = try_pos
                    else:
                        result_params = _minimizer.minimize(p_frame.pointer, params_to_point, options)
            else:
                result_params = _minimizer.minimize(p_frame.pointer, params_to_point, options)
    else:
        result_params = _minimizer.minimize(p_frame.pointer, params_to_point, options)
    # Normalize angle-like params to avoid winding jumps (e.g. rotary dial).
    for i in range(result_params.size()):
        var param = _params[i] if i < _params.size() else null
        var is_angle = _param_is_angle_like(param)
        if not is_angle:
            continue
        var prev = float(_last_result_params[i]) if i < _last_result_params.size() else float(result_params[i])
        var v = float(result_params[i])
        while v - prev > 180.0:
            v -= 360.0
        while prev - v > 180.0:
            v += 360.0
        result_params[i] = v
    # P3: incremental translation patch (skip full rebuild for pure-translation 2D vary)
    # Only safe when the dragged element itself is the param-driven element (direct child of root).
    if fast_translation and _cached_preview != null and _cached_grab.is_finite() and fast_pred_grab.is_finite():
        var delta = fast_pred_grab - _cached_grab
        var elem_p = _find_element_by_id(_cached_preview, ctx.dragged_id)
        var can_patch = elem_p != null and elem_p.parent != null and elem_p.parent.parent == null
        if can_patch:
            var parent_global = elem_p.parent.global_transform
            var local_delta = parent_global.affine_inverse().basis_xform(delta)
            elem_p.transform.origin += local_delta
            _last_result_params = []
            for i in range(result_params.size()):
                _last_result_params.append(result_params[i])
            if _minimizer and _minimizer.cur_params.size() == result_params.size():
                for i in range(result_params.size()):
                    _minimizer.cur_params[i] = result_params[i]
            var optimized_state_p = _state.duplicate(true)
            for i in range(_params.size()):
                COBYLAOptimizer.set_param(optimized_state_p, _params[i], result_params[i])
            var drag_result_p = DragResult.new()
            drag_result_p.preview = _cached_preview
            drag_result_p.drop_state = optimized_state_p
            drag_result_p.active_path = "vary"
            _cached_preview.update_global_transforms()
            var elem_c2 = _find_element_by_id(_cached_preview, ctx.dragged_id)
            if elem_c2:
                var local_off2 = elem_c2._dragology_get_local_offset() if elem_c2.has_method("_dragology_get_local_offset") else Vector2.ZERO
                var grab2 = elem_c2.global_transform * (local_off2 + ctx.anchor_pos)
                drag_result_p.gap = p_frame.pointer.distance_to(grab2)
                drag_result_p.grab_pos = grab2
                _cached_grab = grab2
                _cached_params = result_params.duplicate()
                _cached_is_translation = true
            else:
                drag_result_p.gap = INF
            return drag_result_p

    var same_params = _last_result_params.size() == result_params.size() and _cached_preview != null
    if same_params:
        for i in range(result_params.size()):
            if absf(float(_last_result_params[i]) - float(result_params[i])) > 0.0001:
                same_params = false
                break

    _last_result_params = []
    for i in range(result_params.size()):
        _last_result_params.append(result_params[i])
    # Keep minimizer state in sync to avoid winding jumps
    if _minimizer and _minimizer.cur_params.size() == result_params.size():
        for i in range(result_params.size()):
            _minimizer.cur_params[i] = result_params[i]

    var optimized_state = _state.duplicate(true)
    for i in range(_params.size()):
        COBYLAOptimizer.set_param(optimized_state, _params[i], result_params[i])

    if same_params:
        var drag_result_cached = DragResult.new()
        drag_result_cached.preview = _cached_preview
        drag_result_cached.drop_state = optimized_state
        drag_result_cached.active_path = "vary"
        _cached_preview.update_global_transforms()
        var elem_c = _find_element_by_id(_cached_preview, ctx.dragged_id)
        if elem_c:
            var local_off_c = elem_c._dragology_get_local_offset() if elem_c.has_method("_dragology_get_local_offset") else Vector2.ZERO
            var grab_c = elem_c.global_transform * (local_off_c + ctx.anchor_pos)
            drag_result_cached.gap = p_frame.pointer.distance_to(grab_c)
            drag_result_cached.grab_pos = grab_c
        else:
            drag_result_cached.gap = INF
        return drag_result_cached

    var preview = ctx.draggable.call(optimized_state, ctx.dragged_id)
    _cached_preview = preview
    var drag_result = DragResult.new()
    drag_result.preview = preview
    drag_result.drop_state = optimized_state
    preview.update_global_transforms()
    var elem = _find_element_by_id(preview, ctx.dragged_id)
    if elem:
        var local_off = elem._dragology_get_local_offset() if elem.has_method("_dragology_get_local_offset") else Vector2.ZERO
        var grab = elem.global_transform * (local_off + ctx.anchor_pos)
        drag_result.gap = p_frame.pointer.distance_to(grab)
        drag_result.grab_pos = grab
        _cached_grab = grab
        _cached_is_translation = fast_translation
        _cached_j0 = fast_j0
        _cached_j1 = fast_j1
        _cached_params = result_params.duplicate()

    else:
        drag_result.gap = INF
        _cached_grab = Vector2(INF, INF)
        _cached_is_translation = false
        _cached_params = PackedFloat64Array()
        _cached_grab = Vector2(INF, INF)
        _cached_is_translation = false
    drag_result.active_path = "vary"
    return drag_result

func _param_is_angle_like(p_param) -> bool:
    var parts = []
    if p_param is Array:
        parts = p_param
    else:
        parts = [p_param]
    for part in parts:
        if part is String:
            var s = part.to_lower()
            if "angle" in s or "rotation" in s or "theta" in s or s == "rot" or s.begins_with("rot_") or s.ends_with("_deg"):
                return true
    return false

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

func tree_view(p_props: Dictionary = {}) -> Dictionary:
    var result = super.tree_view(p_props)
    result["label"] = "vary"
    return result
