extends Node2D

var passed = 0
var total = 0

func check(cond: bool, name: String) -> void:
    total += 1
    if cond:
        passed += 1
        print("  PASS: " + name)
    else:
        print("  FAIL: " + name)

func _ready() -> void:
    print("=== Optimization Tests ===")
    
    var params_to_point_1d = func(p: PackedFloat64Array) -> Vector2:
        return Vector2(p[0], 0)
    
    # moves param toward target
    var m = DistanceMinimizer.new([100.0], 0)
    var r = m.minimize(Vector2(150, 0), params_to_point_1d)
    check(absf(r[0] - 150.0) < 1.0, "1D: moves param toward target")
    
    # respects upper-bound constraint
    var constraints_upper = func(p: PackedFloat64Array) -> Array:
        return [0.0 - p[0], p[0] - 240.0]
    var m2 = DistanceMinimizer.new([100.0], 2)
    var r2 = m2.minimize(Vector2(300, 0), params_to_point_1d, {"constraints": constraints_upper})
    check(r2[0] <= 240.0 + 1.0 and r2[0] >= 239.0, "1D: respects upper-bound constraint")
    
    # respects lower-bound constraint
    var m3 = DistanceMinimizer.new([100.0], 2)
    var r3 = m3.minimize(Vector2(-50, 0), params_to_point_1d, {"constraints": constraints_upper})
    check(r3[0] >= 0.0 - 1.0 and r3[0] <= 1.0, "1D: respects lower-bound constraint")
    
    # ignores perpendicular offset
    var m4 = DistanceMinimizer.new([0.0], 0)
    var r4 = m4.minimize(Vector2(120, 50), params_to_point_1d)
    check(absf(r4[0] - 120.0) < 1.0, "1D: ignores perpendicular offset")
    
    # 2D position
    var params_to_point_2d = func(p: PackedFloat64Array) -> Vector2:
        return Vector2(p[0], p[1])
    var m5 = DistanceMinimizer.new([0.0, 0.0], 0)
    var r5 = m5.minimize(Vector2(80, 60), params_to_point_2d)
    check(absf(r5[0] - 80.0) < 2.0 and absf(r5[1] - 60.0) < 2.0, "2D: finds target")
    
    # nonlinear mapping (circle)
    var params_to_point_circle = func(p: PackedFloat64Array) -> Vector2:
        return Vector2(100.0 * cos(p[0]), 100.0 * sin(p[0]))
    var m6 = DistanceMinimizer.new([0.0], 0)
    var r6 = m6.minimize(Vector2(0, 100), params_to_point_circle)
    var pos6 = params_to_point_circle.call(r6)
    check(absf(pos6.x) < 5.0 and absf(pos6.y - 100.0) < 5.0, "Nonlinear: circle top")
    
    # warm-start stability + equality constraint
    var m7 = DistanceMinimizer.new([10.0, 10.0], 2)
    var constraints_eq = func(p: PackedFloat64Array) -> Array:
        return [p[0] + p[1] - 100.0, 100.0 - p[0] - p[1]]
    var r7a = m7.minimize(Vector2(80, 60), params_to_point_2d, {"constraints": constraints_eq})
    var r7b = m7.minimize(Vector2(80, 60), params_to_point_2d, {"constraints": constraints_eq})
    check(absf(r7a[0] - r7b[0]) < 1e-2 and absf(r7a[1] - r7b[1]) < 1e-2, "Warm-start: stable")
    check(absf(r7a[0] - 60.0) < 2.0 and absf(r7a[1] - 40.0) < 2.0, "Equality constraint: x+y=100")
    
    # warm-start from large initial params
    var m8 = DistanceMinimizer.new([200.0, 200.0], 2)
    var r8 = m8.minimize(Vector2(80, 60), params_to_point_2d, {"constraints": constraints_eq})
    check(absf(r8[0] - 60.0) < 2.0 and absf(r8[1] - 40.0) < 2.0, "Equality: from large initial")
    
    # oscillation check: 20 frames static target
    var m9 = DistanceMinimizer.new([10.0, 10.0], 2)
    m9.minimize(Vector2(80, 60), params_to_point_2d, {"constraints": constraints_eq})
    var results: Array = []
    for i in range(20):
        results.append(m9.minimize(Vector2(80, 60), params_to_point_2d, {"constraints": constraints_eq}))
    var stable = true
    for i in range(1, results.size()):
        if absf(results[i][0] - results[0][0]) > 1e-2 or absf(results[i][1] - results[0][1]) > 1e-2:
            stable = false
            break
    check(stable, "Oscillation: 20 static frames stable")
    
    # Timeline non-uniform scaling
    var TRACK_H = 36.0
    var GAP = 6.0
    var BLOCK_W = 80.0
    var TRACK_W = 340.0
    var NUM_TRACKS = 4
    var SCALE_Y = TRACK_H + GAP
    var params_to_point_tl = func(p: PackedFloat64Array) -> Vector2:
        return Vector2(p[0], p[1] * SCALE_Y)
    var constraints_tl = func(p: PackedFloat64Array) -> Array:
        return [0.0 - p[0], p[0] + BLOCK_W - TRACK_W, 0.0 - p[1], p[1] - (NUM_TRACKS - 1)]
    var m10 = DistanceMinimizer.new([100.0, 1.0], 4)
    var r10 = m10.minimize(Vector2(400, -50), params_to_point_tl, {"constraints": constraints_tl})
    check(absf(r10[0] - (TRACK_W - BLOCK_W)) < 5.0 and absf(r10[1] - 0.0) < 1.0, "Timeline: top-right corner")
    
    # oscillation: held past corner
    var m11 = DistanceMinimizer.new([100.0, 1.0], 4)
    for i in range(5):
        var t = float(i) / 4.0
        m11.minimize(Vector2(100.0 + 200.0 * t, (1.0 - t) * SCALE_Y), params_to_point_tl, {"constraints": constraints_tl})
    var target = Vector2(500, -100)
    var results2: Array = []
    for i in range(20):
        results2.append(m11.minimize(target, params_to_point_tl, {"constraints": constraints_tl}))
    var stable2 = true
    for i in range(1, results2.size()):
        if absf(results2[i][0] - results2[0][0]) > 1e-2 or absf(results2[i][1] - results2[0][1]) > 1e-2:
            stable2 = false
            break
    check(stable2, "Timeline: stable past corner")
    check(absf(results2[0][0] - (TRACK_W - BLOCK_W)) < 5.0 and absf(results2[0][1] - 0.0) < 1.0, "Timeline: at corner")
    
    # Cassini oval (todo in upstream, skip)
    
    print("=== %d/%d Optimization Tests Passed ===" % [passed, total])