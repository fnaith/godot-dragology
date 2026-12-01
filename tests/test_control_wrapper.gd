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
	print("=== Control Wrapper Tests ===")

	var c = Button.new()
	c.position = Vector2(10, 20)
	c.size = Vector2(100, 30)
	c.rotation = 0.1
	c.scale = Vector2(1.5, 2.0)
	c.pivot_offset = Vector2(5, 6)
	c.modulate = Color(1, 0.5, 0.25, 0.8)
	c.visible = true
	add_child(c)

	var w = ControlElementWrapper.new("btn", c)
	var props = w._dragology_get_interpolatable_props()
	check(props.get("position") == Vector2(10, 20), "extract: position")
	check(props.get("size") == Vector2(100, 30), "extract: size")
	check(absf(float(props.get("rotation")) - 0.1) < 0.001, "extract: rotation")
	check(props.get("scale") == Vector2(1.5, 2.0), "extract: scale")
	check(props.get("pivot_offset") == Vector2(5, 6), "extract: pivot_offset")
	check((props.get("modulate") as Color).is_equal_approx(Color(1, 0.5, 0.25, 0.8)), "extract: modulate")
	check(props.get("visible") == true, "extract: visible")

	var start = props.duplicate(true)
	var end = {
		"position": Vector2(30, 40),
		"size": Vector2(120, 50),
		"rotation": 0.3,
		"scale": Vector2(2.0, 1.0),
		"pivot_offset": Vector2(10, 12),
		"modulate": Color(0, 1, 0, 1),
		"visible": false,
	}
	var mid = ControlElementWrapper.interpolate_control_props(start, end, 0.5)
	check(mid["position"] == Vector2(20, 30), "interpolate: position")
	check(mid["size"] == Vector2(110, 40), "interpolate: size")
	check(absf(float(mid["rotation"]) - 0.2) < 0.001, "interpolate: rotation")
	check(mid["scale"] == Vector2(1.75, 1.5), "interpolate: scale")
	check(mid["pivot_offset"] == Vector2(7.5, 9), "interpolate: pivot_offset")
	check((mid["modulate"] as Color).a > 0.89 and (mid["modulate"] as Color).a < 0.91, "interpolate: modulate alpha")

	ControlElementWrapper.apply_control_props(c, end)
	check(c.position == Vector2(30, 40), "apply: position")
	check(c.size == Vector2(120, 50), "apply: size")
	check(absf(c.rotation - 0.3) < 0.001, "apply: rotation")
	check(c.scale == Vector2(2.0, 1.0), "apply: scale")
	check(c.pivot_offset == Vector2(10, 12), "apply: pivot_offset")
	check(c.modulate.is_equal_approx(Color(0, 1, 0, 1)), "apply: modulate")
	check(c.visible == false, "apply: visible")

	# Custom hook override (3.2)
	var cc = CustomDragControl.new()
	cc.position = Vector2(1, 2)
	cc.size = Vector2(10, 20)
	cc.custom_value = 0.0
	add_child(cc)
	var cw = ControlElementWrapper.new("cc", cc)
	var cprops = cw._dragology_get_interpolatable_props()
	check(absf(float(cprops.get("custom_value", -1)) - 0.0) < 0.001, "custom: extract custom_value")
	var cstart = cprops.duplicate(true)
	var cend = {"position": Vector2(11, 22), "size": Vector2(10, 20), "custom_value": 10.0}
	cw._dragology_interpolate_props(cstart, cend, 0.5)
	check(absf(cc.custom_value - 5.0) < 0.001, "custom: interpolate custom_value")
	check(cc.position == Vector2(6, 12), "custom: interpolate position")
	ControlElementWrapper.apply_control_props(cc, cend)
	check(absf(cc.custom_value - 10.0) < 0.001, "custom: apply custom_value")

	print("=== %d/%d Control Wrapper Tests Passed ===" % [passed, total])
	if passed == total:
		print("All Control Wrapper tests passed")
	get_tree().quit(0 if passed == total else 1)
