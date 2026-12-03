class_name DistanceMinimizer
extends RefCounted

var cur_params: PackedFloat64Array
var num_constraints: int
var scales: PackedFloat64Array = PackedFloat64Array()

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

    var old_params = cur_params.duplicate()
    var sx = to_scaled.call(cur_params)

    # Avoid degenerate all-zero start
    var all_zero = true
    for i in range(n):
        if sx[i] != 0.0:
            all_zero = false
            break
    if all_zero and n > 0:
        sx[0] = 1.0

    var base_pos = p_params_to_point.call(from_scaled.call(sx))
    var base_dist_sq = base_pos.distance_squared_to(p_target)
    if base_dist_sq <= 0.25:
        if constraints == null:
            return cur_params.duplicate()
        if _max_violation(cur_params, constraints) <= 0.0:
            return cur_params.duplicate()

    # Fast path: unconstrained - direct linear solve using Jacobian (few evals).
    if constraints == null and n > 0 and n <= 3:
        var solved = _solve_unconstrained(sx, base_pos, p_target, p_params_to_point, to_scaled, from_scaled)
        if solved.size() == n:
            cur_params = from_scaled.call(solved)
            var new_pos = p_params_to_point.call(cur_params)
            var new_dist_sq = new_pos.distance_squared_to(p_target)
            if new_dist_sq <= 0.25:
                return cur_params.duplicate()
            # If linear step gave good improvement on a clearly linear mapping, accept.
            # Otherwise fall back to COBYLA for nonlinear cases.
            if new_dist_sq <= base_dist_sq * 0.01:
                return cur_params.duplicate()
            cur_params = old_params

    # Optimization in scaled space (constrained or fallback)
    var rhoend = 1e-3
    var rhobeg = minf(20.0, maxf(1.0, base_pos.distance_to(p_target)))
    var opt = COBYLAOptimizer.new()
    opt.rho_begin = rhobeg
    opt.rho_end = maxf(rhoend, 0.01)
    opt.max_iterations = 80
    opt.good_enough = 0.25  # 0.5px distance squared

    var scaled_constraints: Array = []
    if constraints != null:
        scaled_constraints.append(func(x_scaled: PackedFloat64Array):
            var params = from_scaled.call(x_scaled)
            var gs = constraints.call(params)
            if gs is Array:
                var out: Array = []
                out.resize(gs.size())
                for i in range(gs.size()):
                    out[i] = float(gs[i])
                return out
            return float(gs)
        )

    var scaled_objective = func(x_scaled: PackedFloat64Array) -> float:
        var params = from_scaled.call(x_scaled)
        var point = p_params_to_point.call(params)
        return point.distance_squared_to(p_target)

    var result = opt.optimize(sx, scaled_objective, scaled_constraints, [])
    var scaled_result = result.x
    cur_params = from_scaled.call(scaled_result)

    # Warm-start stability: if no meaningful improvement, keep old params
    var new_pos2 = p_params_to_point.call(cur_params)
    var new_dist_sq2 = new_pos2.distance_squared_to(p_target)
    if new_dist_sq2 >= base_dist_sq - 0.01:
        var keep_old = true
        if constraints != null:
            var old_v = _max_violation(old_params, constraints)
            var new_v = _max_violation(cur_params, constraints)
            if new_v < old_v - 1e-6:
                keep_old = false
        if keep_old:
            cur_params = old_params

    return cur_params.duplicate()

func _solve_unconstrained(p_sx: PackedFloat64Array, p_base_pos: Vector2, p_target: Vector2, p_params_to_point: Callable, p_to_scaled: Callable, p_from_scaled: Callable) -> PackedFloat64Array:
    var n = p_sx.size()
    var eps = 1.0  # 1px in scaled space
    # Build Jacobian J (2 x n): J[:,i] = (f(x+eps*e_i)-f(x)) / eps
    var J: Array[Vector2] = []
    J.resize(n)
    for i in range(n):
        var perturbed = p_sx.duplicate()
        perturbed[i] += eps
        var p2 = p_params_to_point.call(p_from_scaled.call(perturbed))
        J[i] = (p2 - p_base_pos) / eps
    var err = p_target - p_base_pos
    var dp = PackedFloat64Array()
    dp.resize(n)
    for i in range(n):
        dp[i] = 0.0

    if n == 1:
        var j = J[0]
        var denom = j.dot(j)
        if denom < 1e-12:
            return PackedFloat64Array()
        var t = j.dot(err) / denom
        dp[0] = t
    elif n == 2:
        var j0 = J[0]
        var j1 = J[1]
        # Solve J * [a,b]^T = err => 2x2
        var det = j0.x * j1.y - j0.y * j1.x
        if absf(det) < 1e-10:
            # singular: try least-squares per axis via pseudoinverse-like fallback
            var d0 = j0.dot(j0)
            var d1 = j1.dot(j1)
            if d0 > 1e-12:
                dp[0] = j0.dot(err) / d0
            if d1 > 1e-12:
                dp[1] = j1.dot(err) / d1
        else:
            dp[0] = (err.x * j1.y - err.y * j1.x) / det
            dp[1] = (j0.x * err.y - j0.y * err.x) / det
    else:
        # n==3: simple per-column projection fallback
        for i in range(n):
            var j = J[i]
            var denom = j.dot(j)
            if denom > 1e-12:
                dp[i] = j.dot(err) / denom

    var out = p_sx.duplicate()
    for i in range(n):
        out[i] += dp[i]
    return out

func _max_violation(p_params: PackedFloat64Array, p_constraints: Callable) -> float:
    var gs = p_constraints.call(p_params)
    if gs is Array:
        var max_v = 0.0
        for v in gs:
            max_v = maxf(max_v, float(v))
        return max_v
    return float(gs)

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
