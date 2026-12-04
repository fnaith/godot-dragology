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
var _cached_j_count := 0
var _cached_j_valid := false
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

    # Count constraints
    var num_constraints = 0
    if _opts.has("constraint"):
        var cs = _opts["constraint"].call(_state)
        if cs is Array:
            num_constraints = cs.size()
        else:
            num_constraints = 1

    _minimizer = DistanceMinimizer.new(init_params, num_constraints)
    _last_result_params = init_params.duplicate()

    # Constraint function: takes params array, returns constraint values
    if _opts.has("constraint"):
        var constraint_func = _opts["constraint"]
        _constraints_fn = func(params: PackedFloat64Array) -> Array:
            var trial_state = _state.duplicate(true)
            for i in range(_params.size()):
                COBYLAOptimizer.set_param(trial_state, _params[i], params[i])
            var result = constraint_func.call(trial_state)
            if result is Array:
                return result
            return [float(result)]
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
        var skip_solve = _cached_is_translation and _cached_preview != null and _cached_grab.is_finite() and (_params.size() == 2 or _params.size() == 1)
        if skip_solve:
            if _params.size() == 2:
                var dx = p_frame.pointer.x - _cached_grab.x
                var dy = p_frame.pointer.y - _cached_grab.y
                result_params = PackedFloat64Array([base_params[0] + dx, base_params[1] + dy])
                fast_translation = true
                fast_pred_grab = Vector2(_cached_grab.x + dx, _cached_grab.y + dy)
            else:
                var j = _cached_j0
                var denom = j.dot(j)
                var dparam = 0.0
                if denom > 1e-8:
                    dparam = j.dot(p_frame.pointer - _cached_grab) / denom
                result_params = PackedFloat64Array([base_params[0] + dparam])
                fast_translation = true
                fast_j0 = j
                fast_pred_grab = _cached_grab + j * dparam
        else:
            var base_pos := Vector2(INF, INF)
            var have_base := false
            # Stable-J model: estimate base_pos without render
            if _cached_j_valid and _cached_preview != null and _cached_grab.is_finite() and _cached_params.size() == _params.size():
                if _params.size() == 2:
                    base_pos = _cached_grab + _cached_j0 * (base_params[0] - _cached_params[0]) + _cached_j1 * (base_params[1] - _cached_params[1])
                    have_base = true
                elif _params.size() == 1:
                    base_pos = _cached_grab + _cached_j0 * (base_params[0] - _cached_params[0])
                    have_base = true
            if not have_base:
                base_pos = params_to_point.call(base_params)
            if base_pos != Vector2(INF, INF):
                var err = p_frame.pointer - base_pos
                var try_params = base_params.duplicate()
                var used_cached_j = false
                if _params.size() == 2 and _cached_j_valid:
                    var cj0 = _cached_j0
                    var cj1 = _cached_j1
                    var cdet = cj0.x * cj1.y - cj0.y * cj1.x
                    if absf(cdet) > 1e-8:
                        try_params[0] = base_params[0] + (err.x * cj1.y - err.y * cj1.x) / cdet
                        try_params[1] = base_params[1] + (cj0.x * err.y - cj0.y * err.x) / cdet
                        result_params = try_params
                        fast_j0 = cj0
                        fast_j1 = cj1
                        fast_pred_grab = base_pos + cj0 * (try_params[0] - base_params[0]) + cj1 * (try_params[1] - base_params[1])
                        fast_translation = (cj0 - Vector2(1, 0)).length() < 0.05 and (cj1 - Vector2(0, 1)).length() < 0.05
                        used_cached_j = true
                elif _params.size() == 1 and _cached_j_valid:
                    var cj = _cached_j0
                    var cdenom = cj.dot(cj)
                    if cdenom > 1e-8:
                        try_params[0] = base_params[0] + cj.dot(err) / cdenom
                        result_params = try_params
                        fast_j0 = cj
                        fast_pred_grab = base_pos + cj * (try_params[0] - base_params[0])
                        fast_translation = (cj - Vector2(1, 0)).length() < 0.05 or (cj - Vector2(0, 1)).length() < 0.05 or (cj - Vector2(-1, 0)).length() < 0.05 or (cj - Vector2(0, -1)).length() < 0.05
                        used_cached_j = true
                if not used_cached_j:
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
                        if (_cached_j0 - j).length() < 0.01:
                            _cached_j_count += 1
                        else:
                            _cached_j_count = 1
                        _cached_j0 = j
                        _cached_j_valid = _cached_j_count >= 2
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
                            if (_cached_j0 - j0).length() < 0.01 and (_cached_j1 - j1).length() < 0.01:
                                _cached_j_count += 1
                            else:
                                _cached_j_count = 1
                            _cached_j0 = j0
                            _cached_j1 = j1
                            _cached_j_valid = _cached_j_count >= 2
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
    if fast_translation and _cached_preview != null and _cached_grab.is_finite() and fast_pred_grab.is_finite():
        var delta = fast_pred_grab - _cached_grab
        var elem_p = _find_element_by_id(_cached_preview, ctx.dragged_id)
        if elem_p:
            var parent_global = elem_p.parent.global_transform if elem_p.parent else Transform2D.IDENTITY
            var local_delta = parent_global.affine_inverse().basis_xform(delta) if elem_p.parent else delta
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
        _cached_j_valid = false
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
