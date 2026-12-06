extends Node2D

## Ported from upstream Dragology demo: multi-circle-points.

var controller: DragController = null

func _ready() -> void:
	controller = DragController.new()
	controller.initial_state = {
		"circles": [
			{"id": "c1", "x": 100.0, "y": 150.0, "radius": 70.0, "color": "#e57373"},
			{"id": "c2", "x": 350.0, "y": 120.0, "radius": 60.0, "color": "#64b5f6"},
			{"id": "c3", "x": 250.0, "y": 250.0, "radius": 80.0, "color": "#81c784"},
		],
		"points": [
			{"id": "p1", "circleId": "c1", "dx": 20.0, "dy": -10.0},
			{"id": "p2", "circleId": "c1", "dx": -30.0, "dy": 20.0},
			{"id": "p3", "circleId": "c2", "dx": 0.0, "dy": 15.0},
			{"id": "p4", "circleId": "c3", "dx": 25.0, "dy": -25.0},
		],
	}
	controller.draggable = _render_draggable
	add_child(controller)

func _circle_index(circles: Array, cid: String) -> int:
	for i in range(circles.size()):
		if str(circles[i].get("id","")) == cid:
			return i
	return 0

func _circle_by_id(circles: Array, cid: String) -> Dictionary:
	for c in circles:
		if str(c.get("id","")) == cid:
			return c
	return circles[0]

func _render_draggable(p_state: Dictionary, p_dragged_id: String) -> DragElement:
	var root = GroupElement.new("root")
	var circles: Array = p_state.get("circles", [])
	var points: Array = p_state.get("points", [])

	for ci in range(circles.size()):
		var c: Dictionary = circles[ci]
		var cid = str(c.get("id", "c"))
		var is_dragged = cid == p_dragged_id
		var g = GroupElement.new(cid)
		g.add_child(CircleElement.new("ring-" + cid, {
			"cx": float(c.get("x",0)), "cy": float(c.get("y",0)), "r": float(c.get("radius",50)),
			"fill": Color(str(c.get("color", "#888888")), 0.125), "stroke": Color(str(c.get("color", "#888888"))),
			"stroke_width": 3.0 if is_dragged else 2.0,
		}))
		g.props["dragologyZIndex"] = 2 if is_dragged else 1
		g.drag_spec_callback = func() -> DragSpec:
			return DragSpecBuilder.vary(p_state.duplicate(true), [["circles", ci, "x"], ["circles", ci, "y"]])
		root.add_child(g)

	for pi in range(points.size()):
		var point: Dictionary = points[pi]
		var pid = str(point.get("id", "p"))
		var circle = _circle_by_id(circles, str(point.get("circleId", "")))
		var abs_pos = Vector2(float(circle.get("x",0)) + float(point.get("dx",0)), float(circle.get("y",0)) + float(point.get("dy",0)))
		var dot = CircleElement.new(pid, {
			"cx": 0.0, "cy": 0.0, "r": 10.0,
			"fill": Color(str(circle.get("color", "#888888"))), "stroke": Color.WHITE, "stroke_width": 2.0,
		})
		dot.transform = Transform2D(0, abs_pos)
		dot.props["dragologyZIndex"] = 10 if pid == p_dragged_id else 3
		dot.drag_spec_callback = func() -> DragSpec:
			var specs = []
			for target_ci in range(circles.size()):
				var target: Dictionary = circles[target_ci]
				var state_in_circle = p_state.duplicate(true)
				var npoints = (state_in_circle.get("points", []) as Array).duplicate(true)
				var np: Dictionary = (npoints[pi] as Dictionary).duplicate(true)
				np["circleId"] = str(target.get("id",""))
				if str(target.get("id","")) != str(point.get("circleId","")):
					np["dx"] = 0.0
					np["dy"] = 0.0
				npoints[pi] = np
				state_in_circle["points"] = npoints
				specs.append(DragSpecBuilder.vary(state_in_circle, [["points", pi, "dx"], ["points", pi, "dy"]], {
					"constraint": func(s):
						var pnt: Dictionary = s["points"][pi]
						var cdef: Dictionary = s["circles"][target_ci]
						var dx = float(pnt.get("dx",0.0))
						var dy = float(pnt.get("dy",0.0))
						var r = float(cdef.get("radius",0.0)) - 10.0
						return [dx*dx + dy*dy - r*r],
				}))
			return DragSpecBuilder.closest(specs)
		root.add_child(dot)
	return root
