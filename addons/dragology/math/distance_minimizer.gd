class_name DistanceMinimizer
extends RefCounted

var cur_params: PackedFloat64Array
var num_constraints: int
var scales: PackedFloat64Array = PackedFloat64Array()
var explored_values: Array = []
var explored_positions: Array = []

func _init(p_initial_params: Array, p_num_constraints: int) -> void:
    cur_params = PackedFloat64Array()
    cur_params.resize(p_initial_params.size())
    for i in range(p_initial_params.size()):
        cur_params[i] = float(p_initial_params[i])
    num_constraints = p_num_constraints

func minimize(p_target: Vector2, p_params_to_point: Callable, p_options: Dictionary = {}) -> PackedFloat64Array:
    var n = cur_params.size()
    var constraints = p_options.get("constraints", null)
    
    # Estimate scales on first call
    if scales.size() == 0:
        scales = _estimate_scales(p_params_to_point, cur_params)
    
    # Convert to scaled space
    var to_scaled = func(params: PackedFloat64Array) -> PackedFloat64Array:
        var sp = PackedFloat64Array()
        sp.resize(n)
        for i in range(n):
            sp[i] = params[i] * scales[i]
        return sp
    
    var from_scaled = func(scaled: PackedFloat64Array) -> PackedFloat64Array:
        var params = PackedFloat64Array()
        params.resize(n)
        for i in range(n):
            params[i] = scaled[i] / scales[i]
        return params
    
    var sx = to_scaled.call(cur_params)
    
    # COBYLA uses zero as another simplex vertex, so avoid coincidence
    var all_zero = true
    for i in range(n):
        if sx[i] != 0.0:
            all_zero = false
            break
    if all_zero and n > 0:
        sx[0] = 1e-4
    
    var rhoend = 1e-3
    # In scaled space, pixel distance is a natural rhobeg
    var base_pos = p_params_to_point.call(from_scaled.call(sx))
    var rhobeg = minf(20.0, maxf(1.0, base_pos.distance_to(p_target)))
    
    explored_values.clear()
    explored_positions.clear()
    
    # Optimization in scaled space
    var opt = COBYLAOptimizer.new()
    opt.rho_begin = rhobeg
    opt.rho_end = rhoend
    opt.max_iterations = 120
    
    var scaled_constraints: Array = []
    if constraints != null:
        scaled_constraints.append(func(x_scaled: PackedFloat64Array) -> float:
            var params = from_scaled.call(x_scaled)
            var gs = constraints.call(params)
            if gs is Array:
                var max_v = 0.0
                for v in gs:
                    max_v = maxf(max_v, float(v))
                return max_v
            return float(gs)
        )
    
    # Objective in scaled space
    var scaled_objective = func(x_scaled: PackedFloat64Array) -> float:
        var params = from_scaled.call(x_scaled)
        explored_values.append(params.duplicate())
        var point = p_params_to_point.call(params)
        explored_positions.append(point)
        return point.distance_squared_to(p_target)
    
    var result = opt.optimize(sx, scaled_objective, scaled_constraints, [])
    var scaled_result = result.x
    cur_params = from_scaled.call(scaled_result)
    
    return cur_params.duplicate()

func _estimate_scales(p_params_to_point: Callable, p_base_params: PackedFloat64Array) -> PackedFloat64Array:
    var n = p_base_params.size()
    var scales = PackedFloat64Array()
    scales.resize(n)
    var base_pos = p_params_to_point.call(p_base_params)
    var eps = 1e-3
    for i in range(n):
        var perturbed = p_base_params.duplicate()
        perturbed[i] += eps
        var perturbed_pos = p_params_to_point.call(perturbed)
        var sensitivity = perturbed_pos.distance_to(base_pos) / eps
        scales[i] = maxf(sensitivity, 0.01)
    return scales
