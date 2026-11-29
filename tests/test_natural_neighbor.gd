extends Node2D

var passed = 0
var total = 0

func check(cond: bool, label: String) -> void:
	total += 1
	if cond:
		passed += 1
		print("  PASS: " + label)
	else:
		print("  FAIL: " + label)

func assert_weights(result, label: String) -> bool:
	if result == null:
		check(false, label + ": result null")
		return false
	if not (result is Dictionary) or not result.has("weights"):
		check(false, label + ": no weights")
		return false
	return true

func sum_weights(w: Dictionary) -> float:
	var s = 0.0
	for k in w:
		s += float(w[k])
	return s

func _ready() -> void:
	print("=== Natural Neighbor Tests ===")

	# < 3 points
	var r0 = NaturalNeighbor.weights([Vector2(0,0), Vector2(1,1)], Vector2(0.5,0.5))
	check(r0 == null, "nn: <3 points returns null")

	# weights sum to 1
	var pts = [Vector2(0,0), Vector2(10,0), Vector2(10,10), Vector2(0,10), Vector2(5,5)]
	var r1 = NaturalNeighbor.weights(pts, Vector2(3,4))
	if assert_weights(r1, "nn sum"):
		check(absf(sum_weights(r1.weights) - 1.0) < 0.000001, "nn: weights sum to 1")

	# all non-negative
	var r2 = NaturalNeighbor.weights(pts, Vector2(3,4))
	if assert_weights(r2, "nn nonneg"):
		var ok = true
		for k in r2.weights:
			if float(r2.weights[k]) < -0.000001:
				ok = false
		check(ok, "nn: all weights non-negative")

	# barycentric deviation small
	var r3 = NaturalNeighbor.weights(pts, Vector2(3,4))
	if assert_weights(r3, "nn bary"):
		check(float(r3.get("barycentricDeviation", 999)) < 0.000001, "nn: barycentric deviation small")

	# coincident vertex
	var tri = [Vector2(0,0), Vector2(10,0), Vector2(5,10)]
	var r4 = NaturalNeighbor.weights(tri, Vector2(0,0))
	if assert_weights(r4, "nn coincident"):
		check(absf(float(r4.weights.get(0, 0.0)) - 1.0) < 0.000001, "nn: coincident full weight")
		check(r4.weights.size() == 1, "nn: coincident single weight")

	# outside hull returns null
	var r5 = NaturalNeighbor.weights(tri, Vector2(-5,-5))
	check(r5 == null, "nn: outside hull returns null")

	# reproduces linear functions
	var grid: Array = []
	for ix in range(11):
		for iy in range(11):
			grid.append(Vector2(ix, iy))
	var queries = [Vector2(3.7,4.2), Vector2(7.1,2.9), Vector2(5.3,5.7), Vector2(1.3,8.6), Vector2(6.5,3.3)]
	var lin_ok = true
	for q in queries:
		var rr = NaturalNeighbor.weights(grid, q)
		if rr == null:
			lin_ok = false
			continue
		var xr = 0.0; var yr = 0.0
		for idx in rr.weights:
			var w = float(rr.weights[idx])
			xr += w * grid[idx].x
			yr += w * grid[idx].y
		if absf(xr - q.x) > 0.001 or absf(yr - q.y) > 0.001:
			lin_ok = false
	check(lin_ok, "nn: reproduces linear functions")

	# matches barycentric for single triangle
	var qtri = Vector2(2,3)
	var r6 = NaturalNeighbor.weights(tri, qtri)
	if assert_weights(r6, "nn tri bary"):
		var xr2 = 0.0; var yr2 = 0.0
		for idx in r6.weights:
			var w = float(r6.weights[idx])
			xr2 += w * tri[idx].x
			yr2 += w * tri[idx].y
		check(absf(xr2 - 2.0) < 0.0001 and absf(yr2 - 3.0) < 0.0001, "nn: triangle barycentric reproduction")

	# projectOutside returns weights
	var r7 = NaturalNeighbor.weights(tri, Vector2(5,-5), {"projectOutside": true})
	if assert_weights(r7, "nn projectOutside"):
		check(absf(sum_weights(r7.weights) - 1.0) < 0.0001, "nn: projectOutside sums to 1")

	print("=== %d/%d Natural Neighbor Tests Passed ===" % [passed, total])
