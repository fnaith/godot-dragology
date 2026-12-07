extends Node2D

## Ported from upstream Dragology demo: chain-of-links.
## Modes selectable via keys 1-3.

var controller: DragController = null

const NUM_DOTS = 10
const LINK_LENGTH = 40.0
const DOT_RADIUS = 8.0
const MODES = ["With chaining", "No chaining"]

var _mode_index := 0

func _initial() -> Dictionary:
	var dots = []
	var total_w = (NUM_DOTS - 1) * LINK_LENGTH
	var start_x = 300.0 - total_w / 2.0
	for i in range(NUM_DOTS):
		dots.append({"x": start_x + i * LINK_LENGTH, "y": 200.0})
	return {"dots": dots}

func _ready() -> void:
	controller = DragController.new()
	controller.initial_state = _initial()
	controller.draggable = _render_draggable
	add_child(controller)

func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey) or not event.pressed or event.echo:
		return
	var k := event as InputEventKey
	var changed = false
	if k.keycode == KEY_1: _mode_index = 0; changed = true
	elif k.keycode == KEY_2: _mode_index = 1; changed = true
	elif k.keycode == KEY_R:
		controller.state = _initial(); return
	if changed and controller != null:
		controller.state = controller.state.duplicate(true)

func _enforce_sequential(state: Dictionary, dragged_idx: int) -> Dictionary:
	var dots_in: Array = state.get("dots", [])
	var dots = []
	for d in dots_in:
		dots.append({"x": float((d as Dictionary).get("x",0.0)), "y": float((d as Dictionary).get("y",0.0))})
	for i in range(dragged_idx - 1, -1, -1):
		var anchor = Vector2(dots[i+1]["x"], dots[i+1]["y"])
		var current = Vector2(dots[i]["x"], dots[i]["y"])
		var dir = current - anchor
		var dist = dir.length()
		if dist < 0.001:
			dots[i] = {"x": anchor.x - LINK_LENGTH, "y": anchor.y}
		else:
			var target = anchor + dir * (LINK_LENGTH / dist)
			dots[i] = {"x": target.x, "y": target.y}
	for i in range(dragged_idx + 1, dots.size()):
		var anchor = Vector2(dots[i-1]["x"], dots[i-1]["y"])
		var current = Vector2(dots[i]["x"], dots[i]["y"])
		var dir = current - anchor
		var dist = dir.length()
		if dist < 0.001:
			dots[i] = {"x": anchor.x + LINK_LENGTH, "y": anchor.y}
		else:
			var target = anchor + dir * (LINK_LENGTH / dist)
			dots[i] = {"x": target.x, "y": target.y}
	var out = state.duplicate(true)
	out["dots"] = dots
	return out

func _render_draggable(p_state: Dictionary, p_dragged_id: String) -> DragElement:
	var root = GroupElement.new("root")
	root.add_child(TextElement.new("hint", {"text":"mode=%s (1-2, R=reset)" % MODES[_mode_index], "x":10.0,"y":20.0,"font_size":11,"fill":Color("#374151")}))
	var dots: Array = p_state.get("dots", [])
	for i in range(1, dots.size()):
		var prev: Dictionary = dots[i-1]; var cur: Dictionary = dots[i]
		root.add_child(LineElement.new("link-%d" % i, {"x1":float(prev["x"]),"y1":float(prev["y"]),"x2":float(cur["x"]),"y2":float(cur["y"]),"stroke":Color("#999999"),"stroke_width":2.5}))
	for i in range(dots.size()):
		var dot: Dictionary = dots[i]
		var is_dragged = p_dragged_id == ("dot-%d" % i)
		var c = CircleElement.new("dot-%d" % i, {"cx":0.0,"cy":0.0,"r":DOT_RADIUS,"fill":Color("#555555"),"stroke":Color("#333333") if is_dragged else Color("#888888"),"stroke_width":2.5 if is_dragged else 1.5})
		c.transform = Transform2D(0, Vector2(float(dot["x"]), float(dot["y"])))
		c.props["dragologyZIndex"] = 1 if is_dragged else 0
		c.drag_spec_callback = func() -> DragSpec:
			var spec = DragSpecBuilder.vary(p_state.duplicate(true), [["dots", i, "x"], ["dots", i, "y"]]).during(func(s): return _enforce_sequential(s, i))
			if _mode_index == 0:
				return spec.with_chaining()
			else:
				return spec
		root.add_child(c)
	return root
