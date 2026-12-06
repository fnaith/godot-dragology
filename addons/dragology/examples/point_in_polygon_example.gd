extends Node2D

## Ported from upstream Dragology demo: point-in-polygon.

var controller: DragController = null

const CENTER = Vector2(150, 150)
const R = 100.0
const SIDES = 5

func _ready() -> void:
	controller = DragController.new()
	controller.initial_state = {"x": CENTER.x, "y": CENTER.y}
	controller.draggable = _render_draggable
	add_child(controller)

func _vertices() -> Array[Vector2]:
	var out: Array[Vector2] = []
	for i in range(SIDES):
		var ang = deg_to_rad(float(i) * 360.0 / float(SIDES) - 90.0)
		out.append(CENTER + Vector2.from_angle(ang) * R)
	return out

func _render_draggable(p_state: Dictionary, _p_dragged_id: String) -> DragElement:
	var root = GroupElement.new("root")
	var verts = _vertices()

	var poly = PolygonElement.new("boundary", {
		"points": PackedVector2Array(verts),
		"fill": Color.TRANSPARENT, "stroke": Color("#cccccc"), "stroke_width": 2.0,
	})
	root.add_child(poly)

	var p = Vector2(float(p_state.get("x", CENTER.x)), float(p_state.get("y", CENTER.y)))
	var point = CircleElement.new("point", {"cx": 0.0, "cy": 0.0, "r": 14.0, "fill": Color.BLACK})
	point.transform = Transform2D(0, p)
	point.drag_spec_callback = func() -> DragSpec:
		return DragSpecBuilder.vary(p_state.duplicate(true), [["x"], ["y"]], {
			"constraint": func(s):
				var pt = Vector2(float(s.get("x", 0.0)), float(s.get("y", 0.0)))
				var cs = []
				for i in range(verts.size()):
					var a = verts[i]
					var b = verts[(i + 1) % verts.size()]
					# inside for convex polygon: cross(b-a, p-a) >= 0
					var cross = (b - a).cross(pt - a)
					cs.append(-cross)
				return cs,
		})
	root.add_child(point)
	return root
