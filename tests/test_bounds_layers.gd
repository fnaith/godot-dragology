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

func rect_eq(a: Rect2, b: Rect2, eps: float = 0.001) -> bool:
	return absf(a.position.x - b.position.x) < eps and absf(a.position.y - b.position.y) < eps and absf(a.size.x - b.size.x) < eps and absf(a.size.y - b.size.y) < eps

func _ready() -> void:
	print("=== Bounds/Layers Tests ===")

	# --- Bounds (upstream svgx/bounds.test.tsx adaptations) ---
	# polygon points
	var poly = PolygonElement.new("", {"points": PackedVector2Array([Vector2(0, 0), Vector2(10, -5), Vector2(4, 20)])})
	check(rect_eq(poly._dragology_get_bounds(), Rect2(0, -5, 10, 25)), "bounds: polygon points")

	# polyline points (PolygonElement is_polygon=false)
	var pline = PolygonElement.new("", {"points": PackedVector2Array([Vector2(1, 2), Vector2(3, 4)]), "is_polygon": false})
	check(rect_eq(pline._dragology_get_bounds(), Rect2(1, 2, 2, 2)), "bounds: polyline points")

	# polygon without points empty
	var empty_poly = PolygonElement.new("")
	check(rect_eq(empty_poly._dragology_get_bounds(), Rect2(0, 0, 0, 0)), "bounds: empty polygon")

	# rect bounds
	var rect = RectElement.new("", {"x": 10, "y": 20, "width": 300, "height": 40})
	check(rect_eq(rect._dragology_get_bounds(), Rect2(10, 20, 300, 40)), "bounds: rect")

	# circle bounds
	var circle = CircleElement.new("", {"cx": 50, "cy": 60, "r": 10})
	check(rect_eq(circle._dragology_get_bounds(), Rect2(40, 50, 20, 20)), "bounds: circle")

	# line bounds
	var line = LineElement.new("", {"x1": 5, "y1": 10, "x2": -3, "y2": 20})
	check(rect_eq(line._dragology_get_bounds(), Rect2(-3, 10, 8, 10)), "bounds: line")

	# includes polygons inside transformed groups
	var outer = GroupElement.new("")
	var inner = GroupElement.new("")
	inner.transform = Transform2D(0, Vector2(100, 0))
	inner.add_child(PolygonElement.new("", {"points": PackedVector2Array([Vector2(0, 0), Vector2(10, 10)])}))
	outer.add_child(inner)
	check(rect_eq(outer._dragology_get_bounds(), Rect2(100, 0, 10, 10)), "bounds: polygon in transformed group")

	# empty group
	var empty_g = GroupElement.new("")
	check(rect_eq(empty_g._dragology_get_bounds(), Rect2(0, 0, 0, 0)), "bounds: empty group")

	# --- Layers (upstream svgx/layers.test.tsx adaptations) ---
	# pulls nodes with IDs to top level
	var tree1 = GroupElement.new("")
	tree1.add_child(RectElement.new("r1", {"x": 0, "y": 0, "width": 1, "height": 1}))
	tree1.add_child(CircleElement.new("c1", {"cx": 0, "cy": 0, "r": 1}))
	var layered1 = SpeculativeRenderer.layer_elements(tree1)
	check(layered1.by_id.has(""), "layers: root present")
	check(layered1.by_id.has("r1"), "layers: r1 extracted")
	check(layered1.by_id.has("c1"), "layers: c1 extracted")
	check((layered1.by_id[""].element as GroupElement).children.size() == 0, "layers: extracted nodes removed from root")
	check(layered1.by_id["r1"].element is RectElement, "layers: r1 type")
	check(layered1.by_id["c1"].element is CircleElement, "layers: c1 type")

	# accumulates transforms from parent <g> nodes
	var tree2 = GroupElement.new("")
	tree2.transform = Transform2D(0, Vector2(10, 20))
	tree2.add_child(RectElement.new("r1", {"x": 5, "y": 10, "width": 1, "height": 1}))
	var layered2 = SpeculativeRenderer.layer_elements(tree2)
	var r1_ex = layered2.by_id["r1"].element
	check(r1_ex.transform.origin.is_equal_approx(Vector2(10, 20)), "layers: accumulated parent transform")
	check(absf(float(r1_ex.props.get("x", 0)) - 5.0) < 0.001, "layers: original props preserved")

	# preserves other props on ID'd elements
	check(absf(float(r1_ex.props.get("y", 0)) - 10.0) < 0.001, "layers: original y preserved")

	# handles elements without IDs
	var tree3 = GroupElement.new("")
	tree3.add_child(RectElement.new("", {"x": 0, "y": 0, "width": 1, "height": 1}))
	tree3.add_child(CircleElement.new("c1", {"cx": 0, "cy": 0, "r": 1}))
	tree3.add_child(LineElement.new("", {"x1": 0, "y1": 0, "x2": 1, "y2": 1}))
	var layered3 = SpeculativeRenderer.layer_elements(tree3)
	check(layered3.by_id.has(""), "layers: root kept with un-id'd children")
	check(layered3.by_id.has("c1"), "layers: c1 extracted among un-id'd")
	check((layered3.by_id[""].element as GroupElement).children.size() == 2, "layers: 2 un-id'd children remain")

	# mixed nesting levels
	var tree4 = GroupElement.new("")
	tree4.add_child(RectElement.new("r1", {"x": 0, "y": 0, "width": 1, "height": 1}))
	var g4 = GroupElement.new("")
	g4.transform = Transform2D(0, Vector2(10, 10))
	g4.add_child(CircleElement.new("c1", {"cx": 0, "cy": 0, "r": 1}))
	tree4.add_child(g4)
	var layered4 = SpeculativeRenderer.layer_elements(tree4)
	check(layered4.by_id["r1"].element.transform.origin.is_equal_approx(Vector2.ZERO), "layers: top-level r1 identity transform")
	check(layered4.by_id["c1"].element.transform.origin.is_equal_approx(Vector2(10, 10)), "layers: nested c1 accumulated transform")

	# handles a <g> with an id (root ID => no "" entry)
	var tree5 = GroupElement.new("group1")
	tree5.transform = Transform2D(0, Vector2(50, 50))
	tree5.add_child(RectElement.new("", {"x": 0, "y": 0, "width": 1, "height": 1}))
	tree5.add_child(CircleElement.new("", {"cx": 0, "cy": 0, "r": 1}))
	var layered5 = SpeculativeRenderer.layer_elements(tree5)
	check(layered5.by_id.has("group1"), "layers: id'd root extracted")
	check(not layered5.by_id.has(""), "layers: no root entry when root has id")
	check((layered5.by_id["group1"].element as GroupElement).children.size() == 2, "layers: id'd root keeps children")

	# nested <g> with IDs
	var tree6 = GroupElement.new("")
	var g6 = GroupElement.new("")
	g6.transform = Transform2D(0, Vector2(10, 10))
	var inner6 = GroupElement.new("inner")
	inner6.transform = Transform2D(deg_to_rad(45), Vector2.ZERO)
	inner6.add_child(RectElement.new("", {"x": 0, "y": 0, "width": 1, "height": 1}))
	g6.add_child(inner6)
	tree6.add_child(g6)
	var layered6 = SpeculativeRenderer.layer_elements(tree6)
	check(layered6.by_id.has("inner"), "layers: nested id'd group extracted")
	check(layered6.by_id.has(""), "layers: root present for nested id")
	var inner6_ex = layered6.by_id["inner"].element
	var expected6 = Transform2D(0, Vector2(10, 10)) * Transform2D(deg_to_rad(45), Vector2.ZERO)
	check(inner6_ex.transform.is_equal_approx(expected6), "layers: nested id accumulates transforms")

	# extracts nested IDs (ID inside ID) + descendents
	var tree7 = GroupElement.new("")
	tree7.transform = Transform2D(0, Vector2(10, 10))
	var outer7 = GroupElement.new("outer")
	outer7.transform = Transform2D(deg_to_rad(45), Vector2.ZERO)
	outer7.add_child(RectElement.new("inner", {"x": 5, "y": 0, "width": 1, "height": 1}))
	outer7.add_child(CircleElement.new("", {"cx": 0, "cy": 0, "r": 1}))
	tree7.add_child(outer7)
	var layered7 = SpeculativeRenderer.layer_elements(tree7)
	check(layered7.by_id.has("outer"), "layers: outer extracted")
	check(layered7.by_id.has("inner"), "layers: inner extracted")
	check(layered7.descendents.has("outer"), "layers: descendents has outer")
	check(layered7.descendents["outer"].has("inner"), "layers: outer descendent includes inner")
	# outer element should keep non-id child
	check((layered7.by_id["outer"].element as GroupElement).children.size() == 1, "layers: outer keeps non-id child")
	# inner transform accumulated through outer
	var expected7_inner = Transform2D(0, Vector2(10, 10)) * Transform2D(deg_to_rad(45), Vector2.ZERO)
	check(layered7.by_id["inner"].element.transform.is_equal_approx(expected7_inner), "layers: inner accumulates outer transform")

	# stacking paths - Godot adaptation: [z, sibling_index] per ID level
	var tree8 = GroupElement.new("")
	var outer8 = GroupElement.new("outer")
	outer8.props["dragologyZIndex"] = 5
	var inner8 = RectElement.new("inner", {"x": 0, "y": 0, "width": 1, "height": 1})
	inner8.props["dragologyZIndex"] = 3
	outer8.add_child(inner8)
	tree8.add_child(outer8)
	var layered8 = SpeculativeRenderer.layer_elements(tree8)
	var sp_outer = layered8.by_id["outer"].stacking_path
	var sp_inner = layered8.by_id["inner"].stacking_path
	check(sp_outer.size() >= 1 and int(sp_outer[0]) == 5, "layers: outer z-index 5")
	check(sp_inner.size() >= 3 and int(sp_inner[0]) == 5 and int(sp_inner[2]) == 3, "layers: inner inherits outer z and has own z")

	# default z-index 0 when not provided
	var tree9 = GroupElement.new("")
	var outer9 = GroupElement.new("outer")
	outer9.props["dragologyZIndex"] = 5
	outer9.add_child(RectElement.new("inner", {"x": 0, "y": 0, "width": 1, "height": 1}))
	tree9.add_child(outer9)
	var layered9 = SpeculativeRenderer.layer_elements(tree9)
	var sp_inner9 = layered9.by_id["inner"].stacking_path
	check(sp_inner9.size() >= 3 and int(sp_inner9[2]) == 0, "layers: missing z-index defaults to 0")

	# absolute z-index with slash syntax
	var tree10 = GroupElement.new("")
	var outer10 = GroupElement.new("outer")
	outer10.props["dragologyZIndex"] = 5
	var inner10 = RectElement.new("inner", {"x": 0, "y": 0, "width": 1, "height": 1})
	inner10.props["dragologyZIndex"] = "/10"
	outer10.add_child(inner10)
	tree10.add_child(outer10)
	var layered10 = SpeculativeRenderer.layer_elements(tree10)
	check(layered10.by_id["inner"].stacking_path == [10], "layers: absolute z-index /10")

	# negative absolute z-index
	var tree11 = GroupElement.new("")
	var outer11 = GroupElement.new("outer")
	outer11.props["dragologyZIndex"] = 5
	var inner11 = RectElement.new("inner", {"x": 0, "y": 0, "width": 1, "height": 1})
	inner11.props["dragologyZIndex"] = "/-3"
	outer11.add_child(inner11)
	tree11.add_child(outer11)
	var layered11 = SpeculativeRenderer.layer_elements(tree11)
	check(layered11.by_id["inner"].stacking_path == [-3], "layers: absolute z-index /-3")

	# absolute z-index escapes deep nesting
	var tree12 = GroupElement.new("")
	var a12 = GroupElement.new("a"); a12.props["dragologyZIndex"] = 1
	var b12 = GroupElement.new("b"); b12.props["dragologyZIndex"] = 2
	var deep12 = RectElement.new("deep", {"x": 0, "y": 0, "width": 1, "height": 1}); deep12.props["dragologyZIndex"] = "/1"
	var rel12 = RectElement.new("relative", {"x": 0, "y": 0, "width": 1, "height": 1}); rel12.props["dragologyZIndex"] = 3
	b12.add_child(deep12); b12.add_child(rel12)
	a12.add_child(b12); tree12.add_child(a12)
	var layered12 = SpeculativeRenderer.layer_elements(tree12)
	check(int(layered12.by_id["a"].stacking_path[0]) == 1, "layers: a z=1")
	check(int(layered12.by_id["b"].stacking_path[0]) == 1 and int(layered12.by_id["b"].stacking_path[2]) == 2, "layers: b nested z")
	check(layered12.by_id["deep"].stacking_path == [1], "layers: absolute escapes deep nesting")
	check(int(layered12.by_id["relative"].stacking_path[4]) == 3, "layers: relative deep z")

	# opacity accumulation
	var tree13 = GroupElement.new("")
	tree13.props["opacity"] = 0.5
	tree13.add_child(RectElement.new("r1", {"x": 0, "y": 0, "width": 1, "height": 1}))
	var layered13 = SpeculativeRenderer.layer_elements(tree13)
	check(absf(float(layered13.by_id["r1"].element.props.get("opacity", 1.0)) - 0.5) < 0.001, "layers: opacity accumulated")

	# nested opacity multiplication
	var tree14 = GroupElement.new("")
	tree14.props["opacity"] = 0.5
	var g14 = GroupElement.new("")
	g14.props["opacity"] = 0.4
	g14.add_child(RectElement.new("r1", {"x": 0, "y": 0, "width": 1, "height": 1}))
	tree14.add_child(g14)
	var layered14 = SpeculativeRenderer.layer_elements(tree14)
	check(absf(float(layered14.by_id["r1"].element.props.get("opacity", 1.0)) - 0.2) < 0.001, "layers: nested opacity multiplied")

	# element own opacity combined
	var tree15 = GroupElement.new("")
	tree15.props["opacity"] = 0.5
	tree15.add_child(RectElement.new("r1", {"x": 0, "y": 0, "width": 1, "height": 1, "opacity": 0.6}))
	var layered15 = SpeculativeRenderer.layer_elements(tree15)
	check(absf(float(layered15.by_id["r1"].element.props.get("opacity", 1.0)) - 0.3) < 0.001, "layers: own opacity combined")

	# opacity through nested IDs
	var tree16 = GroupElement.new("")
	tree16.props["opacity"] = 0.5
	var outer16 = GroupElement.new("outer")
	outer16.props["opacity"] = 0.8
	outer16.add_child(RectElement.new("inner", {"x": 0, "y": 0, "width": 1, "height": 1}))
	tree16.add_child(outer16)
	var layered16 = SpeculativeRenderer.layer_elements(tree16)
	check(absf(float(layered16.by_id["outer"].element.props.get("opacity", 1.0)) - 0.4) < 0.001, "layers: opacity through outer id")
	check(absf(float(layered16.by_id["inner"].element.props.get("opacity", 1.0)) - 0.4) < 0.001, "layers: opacity through nested id")

	# compareStackingPaths (SyncLayer) - upstream semantics
	var sync = SyncLayer.new()
	check(sync._compare_stacking_paths([0], [1]), "stacking: [0] < [1]")
	check(not sync._compare_stacking_paths([1], [0]), "stacking: [1] !< [0]")
	check(not sync._compare_stacking_paths([1], [1]), "stacking: equal not less")
	# prefix: a shorter, b longer extra >=0 => a < b
	check(sync._compare_stacking_paths([5], [5, 0]), "stacking: parent before child (extra>=0)")
	check(not sync._compare_stacking_paths([5, 0], [5]), "stacking: child not before parent")
	# extra < 0 => child behind parent
	check(sync._compare_stacking_paths([5, -1], [5]), "stacking: negative extra behind parent")
	check(not sync._compare_stacking_paths([5], [5, -1]), "stacking: parent not before negative-extra child")

	# duplicate ID: Godot port warns and keeps first (safe behavior)
	var tree_dup = GroupElement.new("")
	tree_dup.add_child(RectElement.new("dup", {"x": 1, "y": 0, "width": 1, "height": 1}))
	tree_dup.add_child(RectElement.new("dup", {"x": 2, "y": 0, "width": 1, "height": 1}))
	var layered_dup = SpeculativeRenderer.layer_elements(tree_dup)
	check(layered_dup.by_id.has("dup"), "layers: duplicate id keeps entry")
	check(absf(float(layered_dup.by_id["dup"].element.props.get("x", 0)) - 1.0) < 0.001, "layers: duplicate id keeps first")

	# invalid absolute z-index: warns and falls back to [0]
	var tree_bad_z = GroupElement.new("")
	var bad_z = RectElement.new("r1", {"x": 0, "y": 0, "width": 1, "height": 1})
	bad_z.props["dragologyZIndex"] = "/abc"
	tree_bad_z.add_child(bad_z)
	var layered_bad_z = SpeculativeRenderer.layer_elements(tree_bad_z)
	check(layered_bad_z.by_id["r1"].stacking_path == [0], "layers: invalid absolute z-index falls back to [0]")

	print("=== %d/%d Bounds/Layers Tests Passed ===" % [passed, total])
