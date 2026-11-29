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

func _ready() -> void:
	print("=== Delaunay Tests ===")

	# --- coincident points (upstream math/delaunay.test.ts adaptation) ---
	# Upstream throws CoincidentPointsError; GDScript has no exceptions.
	# Godot adaptation: find_coincident_points() static + coincident_pair property.
	var cp1 = DragDelaunay.find_coincident_points([Vector2(1, 2), Vector2(1, 2)])
	check(cp1 != null, "coincident: identical points detected")
	check(cp1 is Dictionary and int(cp1.get("indexA", -1)) == 0 and int(cp1.get("indexB", -1)) == 1, "coincident: identical points indices")

	var cp2 = DragDelaunay.find_coincident_points([Vector2(0, 0), Vector2(1, 1), Vector2(0, 0)])
	check(cp2 != null and int(cp2.indexA) == 0 and int(cp2.indexB) == 2, "coincident: reports correct indices")

	var cp3 = DragDelaunay.find_coincident_points([Vector2(5, 5), Vector2(1, 1), Vector2(5, 5), Vector2(1, 1)])
	check(cp3 != null and int(cp3.indexA) == 0 and int(cp3.indexB) == 2, "coincident: first pair found")

	var cp4 = DragDelaunay.find_coincident_points([Vector2(0, 0), Vector2(1, 0), Vector2(0, 1)])
	check(cp4 == null, "coincident: distinct points allowed")

	# constructor exposes coincident_pair
	var del_c = DragDelaunay.new([Vector2(1, 2), Vector2(1, 2)])
	check(del_c.coincident_pair != null and int(del_c.coincident_pair.indexA) == 0 and int(del_c.coincident_pair.indexB) == 1, "coincident: constructor sets coincident_pair")

	# --- findTriangle (upstream math/delaunay.test.ts adaptation) ---
	var del1 = DragDelaunay.new([Vector2(250, 0), Vector2(250, 50)])
	check(del1.find_triangle(Vector2(250, 55)) == -1, "findTriangle: collinear case #1")

	var del2 = DragDelaunay.new([Vector2(250, 0), Vector2(250, 50)])
	check(del2.find_triangle(Vector2(300, 55)) == -1, "findTriangle: collinear case #2")

	var del3 = DragDelaunay.new([Vector2(250, 0), Vector2(250, 50), Vector2(250, 100)])
	check(del3.find_triangle(Vector2(250, 55)) == -1, "findTriangle: collinear case #3")

	# extra sanity: point inside triangle
	var del4 = DragDelaunay.new([Vector2(0, 0), Vector2(10, 0), Vector2(0, 10)])
	var tri = del4.find_triangle(Vector2(2, 2))
	check(tri >= 0, "findTriangle: point inside triangle")
	check(del4.find_triangle(Vector2(-1, -1)) == -1, "findTriangle: point outside returns -1")

	print("=== %d/%d Delaunay Tests Passed ===" % [passed, total])
