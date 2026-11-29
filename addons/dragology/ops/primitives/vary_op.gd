class_name VaryOp
extends Primitive

var _state: Dictionary
var _params: Array
var _opts: Dictionary
var _optimizer: COBYLAOptimizer

func _init(p_ctx: DragInitContext, p_state: Dictionary, p_params: Array, p_opts: Dictionary = {}) -> void:
    super._init(p_ctx)
    _state = p_state.duplicate(true)
    _params = p_params.duplicate(true)
    _opts = p_opts.duplicate(true)
    _optimizer = COBYLAOptimizer.new()
    name = "vary"

func frame(p_frame: DragFrame) -> DragResult:
    # Build initial point from params
    var x0 = PackedFloat64Array()
    for p in _params:
        x0.append(COBYLAOptimizer.resolve_param(_state, p))

    # Objective: minimize distance between dragged element and pointer
    var objective = func(x: PackedFloat64Array) -> float:
        var trial_state = _state.duplicate(true)
        for i in range(_params.size()):
            COBYLAOptimizer.set_param(trial_state, _params[i], x[i])
        var preview = ctx.draggable.call(trial_state)
        var elem = _find_element_by_id(preview, ctx.dragged_id)
        if elem:
            return p_frame.pointer.distance_to(elem.global_transform.origin)
        return INF

    # Constraints
    var constraints: Array = []
    if _opts.has("constraint"):
        var constraint_func = _opts["constraint"]
        constraints.append(func(x: PackedFloat64Array) -> float:
            var trial_state = _state.duplicate(true)
            for i in range(_params.size()):
                COBYLAOptimizer.set_param(trial_state, _params[i], x[i])
            # Constraint returns <= 0 means satisfied
            # The constraint_func should return a violation amount
            var result = constraint_func.call(trial_state)
            if result is Array:
                var max_v = 0.0
                for v in result:
                    max_v = maxf(max_v, float(v))
                return max_v
            return float(result)
        )

    # Bounds
    var bounds: Array = []
    if _opts.has("bounds"):
        bounds = _opts["bounds"]

    var result = _optimizer.optimize(x0, objective, constraints, bounds)

    var optimized_state = _state.duplicate(true)
    for i in range(_params.size()):
        COBYLAOptimizer.set_param(optimized_state, _params[i], result.x[i])

    var preview = ctx.draggable.call(optimized_state)
    var drag_result = DragResult.new()
    drag_result.preview = preview
    drag_result.drop_state = optimized_state
    drag_result.gap = result.f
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