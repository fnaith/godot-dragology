class_name VaryOp
extends Primitive

var _state: Dictionary
var _params: Array
var _opts: Dictionary
var _minimizer: DistanceMinimizer
var _constraints_fn: Callable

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
            var bounds = elem._dragology_get_bounds()
            if bounds.size != Vector2.ZERO:
                var center = bounds.position + bounds.size / 2.0
                return elem.global_transform * center
            return elem.global_transform.origin
        return Vector2(INF, INF)
    
    var options: Dictionary = {}
    if _constraints_fn.is_valid():
        options["constraints"] = func(params: PackedFloat64Array) -> Array:
            return _constraints_fn.call(params)
    
    var result_params = _minimizer.minimize(p_frame.pointer, params_to_point, options)
    
    var optimized_state = _state.duplicate(true)
    for i in range(_params.size()):
        COBYLAOptimizer.set_param(optimized_state, _params[i], result_params[i])
    
    var preview = ctx.draggable.call(optimized_state, ctx.dragged_id)
    var drag_result = DragResult.new()
    drag_result.preview = preview
    drag_result.drop_state = optimized_state
    var elem = _find_element_by_id(preview, ctx.dragged_id)
    if elem:
        var bounds = elem._dragology_get_bounds()
        var center = bounds.position + bounds.size / 2.0 if bounds.size != Vector2.ZERO else elem.global_transform.origin
        var grab = elem.global_transform * center if bounds.size != Vector2.ZERO else elem.global_transform.origin
        drag_result.gap = p_frame.pointer.distance_to(grab)
        drag_result.grab_pos = grab
    else:
        drag_result.gap = INF
    drag_result.active_path = "vary"
    return drag_result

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