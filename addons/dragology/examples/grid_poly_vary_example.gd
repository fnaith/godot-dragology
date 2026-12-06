extends Node2D

## Ported from upstream Dragology demo: grid-poly-vary.

var controller: DragController = null

const TILE_SIZE = 50.0

func _ready() -> void:
	controller = DragController.new()
	controller.initial_state = {
		"w": 6, "h": 6,
		"points": [Vector2(1, 1), Vector2(4, 2), Vector2(3, 5), Vector2(1, 4)],
	}
	controller.draggable = _render_draggable
	add_child(controller)

func _clamp_point(p: Vector2, w: int, h: int) -> Vector2:
	return Vector2(clampf(p.x, 0.0, float(w - 1)), clampf(p.y, 0.0, float(h - 1)))

func _render_draggable(p_state: Dictionary, _p_dragged_id: String) -> DragElement:
	var root = GroupElement.new("root")
	root.transform = Transform2D(0, Vector2(20, 20))
	var w = int(p_state.get("w", 6))
	var h = int(p_state.get("h", 6))
	var pts: Array = p_state.get("points", [])

	for x in range(w):
		for y in range(h):
			root.add_child(CircleElement.new("g-%d-%d" % [x,y], {
				"cx": x * TILE_SIZE, "cy": y * TILE_SIZE, "r": 5.0, "fill": Color.GRAY,
			}))

	for i in range(pts.size()):
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[(i + 1) % pts.size()]
		root.add_child(LineElement.new("edge-%d" % i, {
			"x1": a.x * TILE_SIZE, "y1": a.y * TILE_SIZE,
			"x2": b.x * TILE_SIZE, "y2": b.y * TILE_SIZE,
			"stroke": Color.BLACK, "stroke_width": 2.0,
		}))

	for i in range(pts.size()):
		var pt: Vector2 = pts[i]
		var handle = CircleElement.new("vertex-%d" % i, {"cx": 0.0, "cy": 0.0, "r": 10.0, "fill": Color.BLACK})
		handle.transform = Transform2D(0, pt * TILE_SIZE)
		handle.drag_spec_callback = func() -> DragSpec:
			return DragSpecBuilder.vary(p_state.duplicate(true), [["points", i, "x"], ["points", i, "y"]]).during(func(s):
				var ns = s.duplicate(true)
				var npts = (ns.get("points", []) as Array).duplicate(true)
				npts[i] = _clamp_point(npts[i], w, h)
				ns["points"] = npts
				return ns
			).on_drop(func(s):
				var ns = s.duplicate(true)
				var npts = (ns.get("points", []) as Array).duplicate(true)
				npts[i] = Vector2(round(npts[i].x), round(npts[i].y))
				ns["points"] = npts
				return ns
			).with_snap_radius(10)
		root.add_child(handle)

	return root
