extends Node2D

## Ported from upstream Dragology demo: chain-of-links (Normal mode).
## Adaptation: mode selector omitted; uses Normal chaining behavior.

var controller: DragController = null

const NUM_DOTS = 10
const LINK_LENGTH = 40.0
const DOT_RADIUS = 8.0

func _ready() -> void:
	controller = DragController.new()
	var dots = []
	var total_w = (NUM_DOTS - 1) * LINK_LENGTH
	var start_x = 300.0 - total_w / 2.0
	for i in range(NUM_DOTS):
		dots.append({"x": start_x + i * LINK_LENGTH, "y": 200.0})
	controller.initial_state = {"dots": dots}
	controller.draggable = _render_draggable
	add_child(controller)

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
	var dots: Array = p_state.get("dots", [])
	for i in range(1, dots.size()):
		var prev: Dictionary = dots[i-1]
		var cur: Dictionary = dots[i]
		root.add_child(LineElement.new("link-%d" % i, {
			"x1": float(prev.get("x",0.0)), "y1": float(prev.get("y",0.0)),
			"x2": float(cur.get("x",0.0)), "y2": float(cur.get("y",0.0)),
			"stroke": Color("#999999"), "stroke_width": 2.5,
		}))
	for i in range(dots.size()):
		var dot: Dictionary = dots[i]
		var is_dragged = p_dragged_id == ("dot-%d" % i)
		var c = CircleElement.new("dot-%d" % i, {
			"cx": 0.0, "cy": 0.0, "r": DOT_RADIUS,
			"fill": Color("#555555"), "stroke": Color("#333333") if is_dragged else Color("#888888"),
			"stroke_width": 2.5 if is_dragged else 1.5,
		})
		c.transform = Transform2D(0, Vector2(float(dot.get("x",0.0)), float(dot.get("y",0.0))))
		c.drag_spec_callback = func() -> DragSpec:
			return DragSpecBuilder.vary(p_state.duplicate(true), [["dots", i, "x"], ["dots", i, "y"]]).during(func(s):
				return _enforce_sequential(s, i)
			).with_chaining()
		root.add_child(c)
	return root
