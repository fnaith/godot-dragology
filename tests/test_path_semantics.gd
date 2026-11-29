extends Node2D

# Adapted from upstream src/svgx/path.test.tsx
# Godot port does not use SVGX data-path strings (/0/1/) or dragologyKey.
# Feasible equivalents: ID-based lookup in DragElement/layered trees and
# accumulated transform semantics (SpeculativeRenderer bakes transforms).

var passed = 0
var total = 0

func check(cond: bool, label: String) -> void:
	total += 1
	if cond:
		passed += 1
		print("  PASS: " + label)
	else:
		print("  FAIL: " + label)

func find_by_id(p_root: DragElement, p_id: String) -> DragElement:
	if p_root == null:
		return null
	if p_root.id == p_id:
		return p_root
	for child in p_root.children:
		var found = find_by_id(child, p_id)
		if found:
			return found
	return null

func _ready() -> void:
	print("=== Path Semantics Tests ===")

	# --- ID-based lookup (upstream findByPath id-based cases) ---
	var tree = GroupElement.new("root")
	tree.add_child(RectElement.new("my-rect", {"x": 0, "y": 0, "width": 10, "height": 10}))
	tree.add_child(CircleElement.new("", {"cx": 0, "cy": 0, "r": 5}))
	var found_rect = find_by_id(tree, "my-rect")
	check(found_rect != null, "path: find by id")
	check(found_rect is RectElement, "path: found element type")

	var found_root = find_by_id(tree, "root")
	check(found_root != null, "path: find root by id")

	check(find_by_id(tree, "missing") == null, "path: missing id returns null")

	# --- Nested child under id (upstream container/1/ adapted to id lookup) ---
	var container = GroupElement.new("container")
	container.add_child(RectElement.new("", {"x": 0, "y": 0, "width": 1, "height": 1}))
	container.add_child(CircleElement.new("inner-circle", {"cx": 0, "cy": 0, "r": 1}))
	tree.add_child(container)
	var found_inner = find_by_id(tree, "inner-circle")
	check(found_inner != null and found_inner is CircleElement, "path: nested child by id")

	# --- Accumulated transform (upstream findByPath accumulatedTransform) ---
	var troot = GroupElement.new("")
	troot.transform = Transform2D(0, Vector2(10, 20))
	var gmid = GroupElement.new("")
	gmid.transform = Transform2D(deg_to_rad(45), Vector2.ZERO)
	var r1 = RectElement.new("r1", {"x": 0, "y": 0, "width": 1, "height": 1})
	gmid.add_child(r1)
	troot.add_child(gmid)
	var layered = SpeculativeRenderer.layer_elements(troot)
	check(layered.by_id.has("r1"), "path: layered contains id")
	var r1_ex = layered.by_id["r1"].element
	var expected = Transform2D(0, Vector2(10, 20)) * Transform2D(deg_to_rad(45), Vector2.ZERO)
	check(r1_ex.transform.is_equal_approx(expected), "path: accumulated transform through nested groups")

	# accumulated transform including element's own transform (id'd element gets accumulated)
	var troot2 = GroupElement.new("")
	troot2.transform = Transform2D(0, Vector2(10, 20))
	var r2 = RectElement.new("r2", {"x": 0, "y": 0, "width": 1, "height": 1})
	r2.transform = Transform2D(0, Vector2(2, 0))  # scale(2) equivalent in position? use scale
	r2.transform = Transform2D(0, Vector2.ZERO).scaled(Vector2(2, 2))
	troot2.add_child(r2)
	var layered2 = SpeculativeRenderer.layer_elements(troot2)
	var r2_ex = layered2.by_id["r2"].element
	var expected2 = Transform2D(0, Vector2(10, 20)) * Transform2D(0, Vector2.ZERO).scaled(Vector2(2, 2))
	check(r2_ex.transform.is_equal_approx(expected2), "path: accumulated transform includes own transform")

	# root with no transforms
	var troot3 = GroupElement.new("")
	troot3.add_child(RectElement.new("r3", {"x": 0, "y": 0, "width": 1, "height": 1}))
	var layered3 = SpeculativeRenderer.layer_elements(troot3)
	check(layered3.by_id["r3"].element.transform.is_equal_approx(Transform2D.IDENTITY), "path: no transform gives identity")

	# --- ID uniqueness (upstream assignPaths throws on duplicate/slash IDs - adapted) ---
	# Godot SpeculativeRenderer warns on duplicate ids and keeps first (safe behavior)
	var dup_tree = GroupElement.new("")
	dup_tree.add_child(RectElement.new("dup", {"x": 1, "y": 0, "width": 1, "height": 1}))
	dup_tree.add_child(CircleElement.new("dup", {"cx": 2, "cy": 0, "r": 1}))
	var dup_layered = SpeculativeRenderer.layer_elements(dup_tree)
	check(dup_layered.by_id.has("dup"), "path: duplicate id present")
	check(dup_layered.by_id["dup"].element is RectElement, "path: duplicate id keeps first")

	print("=== %d/%d Path Semantics Tests Passed ===" % [passed, total])
