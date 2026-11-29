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
	print("=== Transform Tests ===")
	
	# parse_transform: translate
	var t1 = TransformUtils.parse_transform("translate(10, 20)")
	check(t1.origin.is_equal_approx(Vector2(10, 20)), "parse: translate")
	
	# parse: rotate
	var t2 = TransformUtils.parse_transform("rotate(45)")
	check(absf(t2.get_rotation() - deg_to_rad(45)) < 0.001, "parse: rotate")
	
	# parse: scale
	var t3 = TransformUtils.parse_transform("scale(2)")
	check(t3.get_scale().is_equal_approx(Vector2(2, 2)), "parse: scale")
	
	# parse: scale two values
	var t4 = TransformUtils.parse_transform("scale(2, 3)")
	check(t4.get_scale().is_equal_approx(Vector2(2, 3)), "parse: scale(2,3)")
	
	# parse: multiple transforms
	var t5 = TransformUtils.parse_transform("translate(10, 20) rotate(45) scale(2)")
	check(absf(t5.get_rotation() - deg_to_rad(45)) < 0.001, "parse: multi rotation")
	check(t5.get_scale().is_equal_approx(Vector2(2, 2)), "parse: multi scale")
	
	# parse: empty string
	var t6 = TransformUtils.parse_transform("")
	check(t6 == Transform2D.IDENTITY, "parse: empty string")
	
	# serialize: round-trip translate
	var s1 = TransformUtils.serialize_transform(Transform2D(0, Vector2(10, 20)))
	check("translate" in s1 and "10" in s1, "serialize: translate")
	
	# lerp_transform
	var la = Transform2D(0, Vector2(0, 0))
	var lb = Transform2D(0, Vector2(100, 100))
	var lerped = TransformUtils.lerp_transform(la, lb, 0.5)
	check(lerped.origin.is_equal_approx(Vector2(50, 50)), "lerp: translate midpoint")
	
	# lerp at t=0
	var l0 = TransformUtils.lerp_transform(la, lb, 0.0)
	check(l0.origin.is_equal_approx(Vector2(0, 0)), "lerp: t=0")
	
	# lerp at t=1
	var l1 = TransformUtils.lerp_transform(la, lb, 1.0)
	check(l1.origin.is_equal_approx(Vector2(100, 100)), "lerp: t=1")
	
	# local_to_global
	var pt = TransformUtils.local_to_global(Transform2D(0, Vector2(10, 20)), Vector2(5, 5))
	check(pt.is_equal_approx(Vector2(15, 25)), "local_to_global")
	
	# global_to_local
	var pt2 = TransformUtils.global_to_local(Transform2D(0, Vector2(10, 20)), Vector2(15, 25))
	check(pt2.is_equal_approx(Vector2(5, 5)), "global_to_local")

	# serialize: identity -> empty
	check(TransformUtils.serialize_transform(Transform2D.IDENTITY) == "", "serialize: identity empty")

	# serialize: near-zero noise omitted
	var near_id = Transform2D(0.0000001, Vector2(0.0000001, -0.0000001)).scaled(Vector2(1.0000001, 1.0000001))
	check(TransformUtils.serialize_transform(near_id) == "", "serialize: near-zero noise omitted")

	# round-trip: translate+rotate+scale (T*R*S canonical form)
	var rt_src = Transform2D(deg_to_rad(30), Vector2(12, -5)).scaled_local(Vector2(2, 3))
	var rt_str = TransformUtils.serialize_transform(rt_src)
	var rt_back = TransformUtils.parse_transform(rt_str)
	check(rt_back.origin.is_equal_approx(rt_src.origin), "round-trip: origin")
	check(absf(rt_back.get_rotation() - rt_src.get_rotation()) < 0.001, "round-trip: rotation")
	check(rt_back.get_scale().is_equal_approx(rt_src.get_scale()), "round-trip: scale")

	# parse: comma+space args (SVG order: translate then scale => S*T)
	var tc = TransformUtils.parse_transform("translate(10,20) scale(2, 3)")
	check(tc.origin.is_equal_approx(Vector2(20, 60)), "parse: comma args translate+scale origin")
	check(tc.get_scale().is_equal_approx(Vector2(2, 3)), "parse: comma args scale")

	# parse: rotate around point
	var rp = TransformUtils.parse_transform("rotate(90, 10, 10)")
	var rp_pt = rp * Vector2(20, 10)
	check(rp_pt.is_equal_approx(Vector2(10, 20)), "parse: rotate around point")

	# lerp: shortest path rotation
	var ra = Transform2D(deg_to_rad(350), Vector2.ZERO)
	var rb = Transform2D(deg_to_rad(10), Vector2.ZERO)
	var rmid = TransformUtils.lerp_transform(ra, rb, 0.5)
	var rmid_deg = rad_to_deg(rmid.get_rotation())
	check(absf(fmod(rmid_deg + 360.0, 360.0)) < 1.0 or absf(rmid_deg - 360.0) < 1.0, "lerp: shortest path rotation")

	# global_to_local: singular transform fallback
	var singular = Transform2D(Vector2.ZERO, Vector2.ZERO, Vector2(5, 5))
	var sg = TransformUtils.global_to_local(singular, Vector2(7, 8))
	check(sg.is_equal_approx(Vector2(7, 8)), "global_to_local: singular fallback")

	# serialize/round-trip: reflected transform (mathematical equivalence)
	var neg = Transform2D(0, Vector2.ZERO).scaled(Vector2(-1, 1))
	var neg_s = TransformUtils.serialize_transform(neg)
	var neg_back = TransformUtils.parse_transform(neg_s)
	var p_in = Vector2(3, 4)
	check((neg * p_in).is_equal_approx(neg_back * p_in), "serialize: reflected transform round-trip")

	print("=== %d/%d Transform Tests Passed ===" % [passed, total])
