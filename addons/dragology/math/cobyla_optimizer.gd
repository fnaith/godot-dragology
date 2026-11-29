class_name COBYLAOptimizer
extends RefCounted

var rho_begin: float = 0.5
var rho_end: float = 1e-6
var max_iterations: int = 2000
var good_enough: float = -1.0  # if >=0, stop when best objective <= this

func optimize(p_x0: PackedFloat64Array, p_objective: Callable, p_constraints: Array = [], p_bounds: Array = []) -> Dictionary:
    var n = p_x0.size()
    var m = p_constraints.size()
    
    # Constraint penalty coefficient
    var penalty_coeff = 1e5
    
    # Combined objective: f(x) + penalty * sum(violations)
    var combined_obj = func(x: PackedFloat64Array) -> float:
        var f = p_objective.call(x)
        var penalty = 0.0
        for c in p_constraints:
            var v = c.call(x)
            if v is Array:
                for vi in v:
                    if float(vi) > 0:
                        penalty += float(vi)
            else:
                if float(v) > 0:
                    penalty += float(v)
        # Also apply bounds
        for i in range(n):
            if p_bounds.size() > i and p_bounds[i] is Array and p_bounds[i].size() >= 2:
                var lo = float(p_bounds[i][0])
                var hi = float(p_bounds[i][1])
                if x[i] < lo:
                    penalty += (lo - x[i]) * penalty_coeff
                if x[i] > hi:
                    penalty += (x[i] - hi) * penalty_coeff
        return f + penalty_coeff * penalty
    
    # Nelder-Mead with bounds projection
    var simplex: Array[PackedFloat64Array] = []
    var x = p_x0.duplicate()
    # Apply bounds to x0
    for i in range(n):
        if p_bounds.size() > i and p_bounds[i] is Array and p_bounds[i].size() >= 2:
            x[i] = clampf(x[i], float(p_bounds[i][0]), float(p_bounds[i][1]))
    
    simplex.append(x.duplicate())
    for i in range(n):
        var point = x.duplicate()
        var step = rho_begin
        if absf(x[i]) > 1e-8:
            step = rho_begin * absf(x[i])
        point[i] += step
        if p_bounds.size() > i and p_bounds[i] is Array and p_bounds[i].size() >= 2:
            point[i] = clampf(point[i], float(p_bounds[i][0]), float(p_bounds[i][1]))
        simplex.append(point)
    
    var f_values: Array[float] = []
    for point in simplex:
        f_values.append(combined_obj.call(point))
    
    var iterations = 0
    var rho = rho_begin
    var converged = false
    
    # Early exit if initial simplex is already good enough
    var _init_best = 0
    for i in range(1, f_values.size()):
        if f_values[i] < f_values[_init_best]:
            _init_best = i
    var _skip = good_enough >= 0.0 and f_values[_init_best] <= good_enough
    
    while not _skip and rho > rho_end and iterations < max_iterations:
        iterations += 1
        
        # Find best, worst, second worst
        var best_idx = 0
        var worst_idx = 0
        var second_worst_idx = 0
        for i in range(simplex.size()):
            if f_values[i] < f_values[best_idx]:
                best_idx = i
            if f_values[i] > f_values[worst_idx]:
                worst_idx = i
        for i in range(simplex.size()):
            if i != worst_idx and f_values[i] > f_values[second_worst_idx] and f_values[i] <= f_values[worst_idx]:
                second_worst_idx = i
        
        # Centroid
        var centroid = PackedFloat64Array()
        centroid.resize(n)
        for i in range(n):
            centroid[i] = 0.0
        for i in range(simplex.size()):
            if i != worst_idx:
                for j in range(n):
                    centroid[j] += simplex[i][j]
        for j in range(n):
            centroid[j] /= (simplex.size() - 1)
        
        # Reflection
        var reflected = PackedFloat64Array()
        reflected.resize(n)
        for i in range(n):
            reflected[i] = centroid[i] + (centroid[i] - simplex[worst_idx][i])
            if p_bounds.size() > i and p_bounds[i] is Array and p_bounds[i].size() >= 2:
                reflected[i] = clampf(reflected[i], float(p_bounds[i][0]), float(p_bounds[i][1]))
        
        var f_reflected = combined_obj.call(reflected)
        
        if f_reflected < f_values[best_idx]:
            # Expansion
            var expanded = PackedFloat64Array()
            expanded.resize(n)
            for i in range(n):
                expanded[i] = centroid[i] + 2.0 * (centroid[i] - simplex[worst_idx][i])
                if p_bounds.size() > i and p_bounds[i] is Array and p_bounds[i].size() >= 2:
                    expanded[i] = clampf(expanded[i], float(p_bounds[i][0]), float(p_bounds[i][1]))
            var f_expanded = combined_obj.call(expanded)
            if f_expanded < f_reflected:
                simplex[worst_idx] = expanded
                f_values[worst_idx] = f_expanded
            else:
                simplex[worst_idx] = reflected
                f_values[worst_idx] = f_reflected
        elif f_reflected < f_values[second_worst_idx]:
            simplex[worst_idx] = reflected
            f_values[worst_idx] = f_reflected
        else:
            # Contraction
            var contracted = PackedFloat64Array()
            contracted.resize(n)
            for i in range(n):
                contracted[i] = centroid[i] + 0.5 * (simplex[worst_idx][i] - centroid[i])
                if p_bounds.size() > i and p_bounds[i] is Array and p_bounds[i].size() >= 2:
                    contracted[i] = clampf(contracted[i], float(p_bounds[i][0]), float(p_bounds[i][1]))
            var f_contracted = combined_obj.call(contracted)
            if f_contracted < f_values[worst_idx]:
                simplex[worst_idx] = contracted
                f_values[worst_idx] = f_contracted
            else:
                # Shrink
                for i in range(simplex.size()):
                    if i != best_idx:
                        for j in range(n):
                            simplex[i][j] = simplex[best_idx][j] + 0.5 * (simplex[i][j] - simplex[best_idx][j])
                            if p_bounds.size() > j and p_bounds[j] is Array and p_bounds[j].size() >= 2:
                                simplex[i][j] = clampf(simplex[i][j], float(p_bounds[j][0]), float(p_bounds[j][1]))
                        f_values[i] = combined_obj.call(simplex[i])
                rho *= 0.5
        
        # Check convergence
        var max_diff = 0.0
        for i in range(simplex.size()):
            for j in range(n):
                max_diff = maxf(max_diff, absf(simplex[i][j] - simplex[best_idx][j]))
        if max_diff < rho_end:
            converged = true
            break
        # Early exit: good enough for interactive drag
        if good_enough >= 0.0 and f_values[best_idx] <= good_enough:
            break
    
    # Find best
    var best_idx = 0
    for i in range(1, simplex.size()):
        if f_values[i] < f_values[best_idx]:
            best_idx = i
    
    var best_x = simplex[best_idx].duplicate()
    var best_f = p_objective.call(best_x)
    
    return { "x": best_x, "f": best_f, "iterations": iterations, "converged": converged }

# Constraint helpers
static func in_order(p_values: Array) -> Array:
    var result: Array = []
    for i in range(p_values.size() - 1):
        result.append(p_values[i] - p_values[i + 1])  # <= 0 means a <= b
    # Actually inOrder means ascending: a <= b, so violation = a - b (>0 means violated)
    var fixed: Array = []
    for i in range(p_values.size() - 1):
        fixed.append(p_values[i] - p_values[i + 1])
    return fixed

static func less_than(p_a: float, p_b: float) -> float:
    return p_a - p_b

static func more_than(p_a: float, p_b: float) -> float:
    return p_b - p_a

static func equal_constraint(p_a: float, p_b: float) -> Array:
    return [p_a - p_b, p_b - p_a]

static func and_constraints(p_constraints: Array) -> Array:
    return p_constraints

# Param path resolution
static func resolve_param(p_state: Dictionary, p_path: Array) -> float:
    var current = p_state
    for segment in p_path:
        if current is Dictionary and current.has(segment):
            current = current[segment]
        elif current is Array and segment is int:
            current = current[segment]
        else:
            push_error("Cannot resolve param path: " + str(p_path))
            return 0.0
    return float(current)

static func set_param(p_state: Dictionary, p_path: Array, p_value: float) -> void:
    var current = p_state
    for i in range(p_path.size() - 1):
        var segment = p_path[i]
        if current is Dictionary:
            if not current.has(segment):
                current[segment] = {}
            current = current[segment]
        elif current is Array:
            current = current[segment]
    var last = p_path[p_path.size() - 1]
    if current is Dictionary:
        current[last] = p_value
    elif current is Array:
        current[last] = p_value
