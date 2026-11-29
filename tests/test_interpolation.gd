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
	print("=== Interpolation Tests ===")
	
	# lerp_element: numeric props at t=0.5
	var ra = RectElement.new("ra", {"x": 0, "y": 0, "width": 100, "height": 100, "fill": Color.RED})
	var rb = RectElement.new("rb", {"x": 100, "y": 50, "width": 200, "height": 150, "fill": Color.BLUE})
	var mid = InterpolationEngine.lerp_element(ra, rb, 0.5)
	check(absf(float(mid.props.get("x", 0)) - 50.0) < 0.01, "lerp: x midpoint")
	check(absf(float(mid.props.get("y", 0)) - 25.0) < 0.01, "lerp: y midpoint")
	check(absf(float(mid.props.get("width", 0)) - 150.0) < 0.01, "lerp: width midpoint")
	check(absf(float(mid.props.get("height", 0)) - 125.0) < 0.01, "lerp: height midpoint")
	
	# lerp at t=0
	var l0 = InterpolationEngine.lerp_element(ra, rb, 0.0)
	check(absf(float(l0.props.get("x", 0)) - 0.0) < 0.01, "lerp: t=0 x")
	check(absf(float(l0.props.get("width", 0)) - 100.0) < 0.01, "lerp: t=0 width")
	
	# lerp at t=1
	var l1 = InterpolationEngine.lerp_element(ra, rb, 1.0)
	check(absf(float(l1.props.get("x", 0)) - 100.0) < 0.01, "lerp: t=1 x")
	check(absf(float(l1.props.get("width", 0)) - 200.0) < 0.01, "lerp: t=1 width")
	
	# color lerp
	var color_mid = mid.props.get("fill", Color.WHITE)
	check(color_mid.r > 0.4 and color_mid.r < 0.6, "lerp: color r midpoint")
	
	# lerp_element: CircleElement
	var ca = CircleElement.new("ca", {"cx": 0, "cy": 0, "r": 10, "fill": Color.WHITE})
	var cb = CircleElement.new("cb", {"cx": 100, "cy": 100, "r": 50, "fill": Color.BLACK})
	var cmid = InterpolationEngine.lerp_element(ca, cb, 0.5)
	check(absf(float(cmid.props.get("cx", 0)) - 50.0) < 0.01, "lerp circle: cx midpoint")
	check(absf(float(cmid.props.get("cy", 0)) - 50.0) < 0.01, "lerp circle: cy midpoint")
	check(absf(float(cmid.props.get("r", 0)) - 30.0) < 0.01, "lerp circle: r midpoint")
	
	# lerp layered
	var group_a = GroupElement.new("ga")
	group_a.add_child(RectElement.new("r1", {"x": 0, "y": 0, "width": 50, "height": 50}))
	var group_b = GroupElement.new("gb")
	group_b.add_child(RectElement.new("r1", {"x": 100, "y": 100, "width": 100, "height": 100}))
	var layered_a = SpeculativeRenderer.layer_elements(group_a)
	var layered_b = SpeculativeRenderer.layer_elements(group_b)
	var layered_mid = InterpolationEngine.lerp_layered(layered_a, layered_b, 0.5)
	check(layered_mid.has("by_id"), "lerp layered: has by_id")
	
	# lerp transform
	var ta = Transform2D(0, Vector2(0, 0))
	var tb = Transform2D(0, Vector2(100, 100))
	var tmid = TransformUtils.lerp_transform(ta, tb, 0.5)
	check(tmid.origin.is_equal_approx(Vector2(50, 50)), "lerp transform: midpoint")

	# fade_element: scales opacity and syncs typed field
	var fade_src = RectElement.new("f1", {"x": 0, "y": 0, "width": 10, "height": 10, "fill": Color.WHITE, "opacity": 0.8})
	var faded_half = InterpolationEngine.fade_element(fade_src, 0.5)
	check(faded_half != null, "fade: half visible")
	check(absf(float(faded_half.props.get("opacity", 0)) - 0.4) < 0.01, "fade: opacity scaled")
	check(absf(faded_half.opacity - 0.4) < 0.01, "fade: typed opacity synced")
	var faded_out = InterpolationEngine.fade_element(fade_src, 0.0)
	check(faded_out == null, "fade: zero disappears")

	# emerge: augment_with_emerging used by lerp_layered
	var origin_el = RectElement.new("origin", {"x": 10, "y": 20, "width": 30, "height": 40, "fill": Color.RED})
	var new_el = RectElement.new("new", {"x": 100, "y": 200, "width": 30, "height": 40, "fill": Color.RED, "dragologyEmergeFrom": "origin"})
	var a_map = {"by_id": {"origin": {"element": origin_el, "stacking_path": [0]}}, "descendents": {}}
	var b_map = {"by_id": {"origin": {"element": origin_el, "stacking_path": [0]}, "new": {"element": new_el, "stacking_path": [1]}}, "descendents": {}}
	var emerge_mid = InterpolationEngine.lerp_layered(a_map, b_map, 0.5)
	check(emerge_mid.by_id.has("new"), "emerge: new element present at t=0.5")
	var emerged = emerge_mid.by_id["new"].element
	check(absf(emerged.opacity - 0.5) < 0.05, "emerge: opacity interpolated")
	var emerge_t0 = InterpolationEngine.lerp_layered(a_map, b_map, 0.0)
	check(emerge_t0.by_id.has("new"), "emerge: synthetic present at t=0")
	check(emerge_t0.by_id["new"].element.opacity < 0.01, "emerge: t=0 opacity near zero")
	
	print("=== %d/%d Interpolation Tests Passed ===" % [passed, total])
