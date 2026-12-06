extends Node2D

## Ported from upstream Dragology demo: dragon.
## Adaptation: fixed level/tilt config (no UI controls).

var controller: DragController = null

const LEVELS = 9
const TILT_ENABLED = true

func _ready() -> void:
	controller = DragController.new()
	controller.initial_state = {
		"from": {"x": 300.0, "y": 150.0},
		"to": {"x": 40.0, "y": 60.0},
		"squareness": 0.4,
		"tilt": 0.0,
	}
	controller.draggable = _render_draggable
	add_child(controller)

func _v2(d: Dictionary, key: String) -> Vector2:
	var p: Dictionary = d.get(key, {})
	return Vector2(float(p.get("x",0.0)), float(p.get("y",0.0)))

func _dragon(p1: Vector2, p2: Vector2, dir: float, level: int, id: String, p_state: Dictionary, root: DragElement) -> void:
	if level == 0:
		var line = LineElement.new(id, {"x1":p1.x,"y1":p1.y,"x2":p2.x,"y2":p2.y,"stroke":Color.BLACK,"stroke_width":4.0})
		line.drag_spec_callback = func() -> DragSpec:
			var params = [["squareness"]]
			if TILT_ENABLED:
				params.append(["tilt"])
			return DragSpecBuilder.vary(p_state.duplicate(true), params, {
				"constraint": func(s: Dictionary):
					return DragSpecBuilder.in_order([-0.8, float(s.get("squareness",0.0)), 0.8])
			})
		root.add_child(line)
	else:
		var mid = (p1 + p2) / 2.0
		var diff = p2 - p1
		var squareness = float(p_state.get("squareness",0.0))
		var tilt = float(p_state.get("tilt",0.0))
		var rotated = diff * (squareness * dir)
		rotated = rotated.rotated(deg_to_rad(90.0 + tilt))
		mid += rotated
		_dragon(p1, mid, -1.0, level - 1, id + "-0", p_state, root)
		_dragon(mid, p2, 1.0, level - 1, id + "-1", p_state, root)

func _render_draggable(p_state: Dictionary, _p_dragged_id: String) -> DragElement:
	var root = GroupElement.new("root")
	_dragon(_v2(p_state,"from"), _v2(p_state,"to"), -1.0, LEVELS, "line", p_state, root)

	var from = _v2(p_state,"from")
	var cfrom = CircleElement.new("from", {"cx":0.0,"cy":0.0,"r":8.0,"fill":Color.RED})
	cfrom.transform = Transform2D(0, from)
	cfrom.drag_spec_callback = func() -> DragSpec:
		return DragSpecBuilder.vary(p_state.duplicate(true), [["from","x"],["from","y"]])
	root.add_child(cfrom)

	var to = _v2(p_state,"to")
	var cto = CircleElement.new("to", {"cx":0.0,"cy":0.0,"r":8.0,"fill":Color.BLUE})
	cto.transform = Transform2D(0, to)
	cto.drag_spec_callback = func() -> DragSpec:
		return DragSpecBuilder.vary(p_state.duplicate(true), [["to","x"],["to","y"]])
	root.add_child(cto)
	return root
