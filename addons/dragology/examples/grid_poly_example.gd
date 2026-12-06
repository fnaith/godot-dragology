extends Node2D

## Ported from upstream Dragology demo: grid-poly.
## Adaptation: manual enumeration replaces amb/produceAmb.

var controller: DragController = null

const TILE_SIZE = 50.0

func _ready() -> void:
	controller = DragController.new()
	controller.initial_state = {
		"w": 6, "h": 6,
		"points": [Vector2i(1, 1), Vector2i(4, 2), Vector2i(3, 5), Vector2i(1, 4)],
	}
	controller.draggable = _render_draggable
	add_child(controller)

func _has_duplicate(points: Array) -> bool:
	for i in range(points.size()):
		for j in range(i + 1, points.size()):
			if points[i] == points[j]:
				return true
	return false

func _render_draggable(p_state: Dictionary, _p_dragged_id: String) -> DragElement:
	var root = GroupElement.new("root")
	root.transform = Transform2D(0, Vector2(20, 20))
	var w = int(p_state.get("w", 6))
	var h = int(p_state.get("h", 6))
	var pts: Array = p_state.get("points", [])

	for x in range(w):
		for y in range(h):
			root.add_child(CircleElement.new("g-%d-%d" % [x,y], {"cx": x * TILE_SIZE, "cy": y * TILE_SIZE, "r": 5.0, "fill": Color.GRAY}))
	for i in range(pts.size()):
		var a: Vector2i = pts[i]
		var b: Vector2i = pts[(i + 1) % pts.size()]
		root.add_child(LineElement.new("edge-%d" % i, {"x1":a.x*TILE_SIZE,"y1":a.y*TILE_SIZE,"x2":b.x*TILE_SIZE,"y2":b.y*TILE_SIZE,"stroke":Color.BLACK,"stroke_width":2.0}))

	for i in range(pts.size()):
		var pt: Vector2i = pts[i]
		var handle = CircleElement.new("vertex-%d" % i, {"cx":0.0,"cy":0.0,"r":10.0,"fill":Color.BLACK})
		handle.transform = Transform2D(0, Vector2(pt.x * TILE_SIZE, pt.y * TILE_SIZE))
		handle.drag_spec_callback = func() -> DragSpec:
			var states = []
			for x in range(w):
				for y in range(h):
					var ns = p_state.duplicate(true)
					var npts = (ns.get("points", []) as Array).duplicate()
					npts[i] = Vector2i(x, y)
					if _has_duplicate(npts):
						continue
					ns["points"] = npts
					states.append(ns)
			return DragSpecBuilder.between(states)
		root.add_child(handle)
	return root
