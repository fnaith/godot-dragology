class_name COBYLAOptimizer
extends RefCounted

var rho_begin: float = 0.5
var rho_end: float = 1e-6
var max_iterations: int = 1000

func optimize(p_x0: PackedFloat64Array, p_objective: Callable, p_constraints: Array = [], p_bounds: Array = []) -> Dictionary:
    var n = p_x0.size()
    var m = p_constraints.size()
    var rho = rho_begin
    var x = p_x0.duplicate()
    var best_x = x.duplicate()
    var best_f = p_objective.call(x)
    var iterations = 0

    # Simple Nelder-Mead style optimization (simplified COBYLA)
    # For Dragology's typical 1-2 param problems, this is sufficient
    var simplex: Array[PackedFloat64Array] = []
    simplex.append(x.duplicate())

    # Build simplex
    for i in range(n):
        var point = x.duplicate()
        point[i] += rho
        # Apply bounds
        if p_bounds.size() > i:
            point[i] = clamp(point[i], p_bounds[i][0], p_bounds[i][1])
        simplex.append(point)

    # Evaluate simplex
    var f_values: Array[float] = []
    for point in simplex:
        f_values.append(p_objective.call(point))

    # Iterative optimization
    while rho > rho_end and iterations < max_iterations:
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

        # Check constraints
        var constraints_satisfied = true
        for c in p_constraints:
            if c.call(simplex[best_idx]) > 0:
                constraints_satisfied = false
                break

        if not constraints_satisfied:
            # Penalty approach: add constraint violation to objective
            pass

        # Centroid of all points except worst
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
            if p_bounds.size() > i:
                reflected[i] = clamp(reflected[i], p_bounds[i][0], p_bounds[i][1])

        var f_reflected = p_objective.call(reflected)

        if f_reflected < f_values[best_idx]:
            # Expansion
            var expanded = PackedFloat64Array()
            expanded.resize(n)
            for i in range(n):
                expanded[i] = centroid[i] + 2.0 * (centroid[i] - simplex[worst_idx][i])
                if p_bounds.size() > i:
                    expanded[i] = clamp(expanded[i], p_bounds[i][0], p_bounds[i][1])
            var f_expanded = p_objective.call(expanded)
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
                if p_bounds.size() > i:
                    contracted[i] = clamp(contracted[i], p_bounds[i][0], p_bounds[i][1])
            var f_contracted = p_objective.call(contracted)
            if f_contracted < f_values[worst_idx]:
                simplex[worst_idx] = contracted
                f_values[worst_idx] = f_contracted
            else:
                # Shrink
                for i in range(simplex.size()):
                    if i != best_idx:
                        for j in range(n):
                            simplex[i][j] = simplex[best_idx][j] + 0.5 * (simplex[i][j] - simplex[best_idx][j])
                        f_values[i] = p_objective.call(simplex[i])
                rho *= 0.5

        # Update best
        for i in range(simplex.size()):
            if f_values[i] < best_f:
                best_f = f_values[i]
                best_x = simplex[i].duplicate()

    return { "x": best_x, "f": best_f, "iterations": iterations, "converged": rho <= rho_end }

## Constraint Helpers

static func in_order(p_values: Array) -> Callable:
    return func(x: PackedFloat64Array) -> float:
        # x is the full state; check ordering of specified values
        # Simplified: caller provides indices
        return 0.0

static func less_than(p_a: float, p_b: float) -> Callable:
    return func(x: PackedFloat64Array) -> float:
        return p_a - p_b  # <= 0 means satisfied

static func more_than(p_a: float, p_b: float) -> Callable:
    return func(x: PackedFloat64Array) -> float:
        return p_b - p_a  # <= 0 means satisfied

static func equal_constraint(p_a: float, p_b: float) -> Callable:
    return func(x: PackedFloat64Array) -> float:
        return absf(p_a - p_b) - 1e-6

static func and_constraints(p_constraints: Array[Callable]) -> Callable:
    return func(x: PackedFloat64Array) -> float:
        var max_violation = 0.0
        for c in p_constraints:
            max_violation = maxf(max_violation, c.call(x))
        return max_violation

## Param Path Resolution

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